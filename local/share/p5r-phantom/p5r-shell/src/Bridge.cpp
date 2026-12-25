#include "Bridge.h"

#include <QCoreApplication>
#include <QDate>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QProcess>
#include <QRegularExpression>
#include <QSet>
#include <QVariantMap>

static QByteArray hyprQuery(const QString &runtimeDir, const QString &sig, const QByteArray &req) {
    if (runtimeDir.isEmpty() || sig.isEmpty()) return {};
    QLocalSocket s;
    s.connectToServer(runtimeDir + QStringLiteral("/hypr/") + sig + QStringLiteral("/.socket.sock"));
    if (!s.waitForConnected(150)) return {};
    s.write(req);
    s.flush();
    QByteArray out;
    while (s.waitForReadyRead(150)) {
        out.append(s.readAll());
    }
    return out;
}

P5RBridge::P5RBridge(QObject *parent)
    : QObject(parent)
{
    const QString home = QDir::homePath();
    m_themeDir = home + QStringLiteral("/.local/share/p5r-phantom");
    const QString stateDir = home + QStringLiteral("/.local/state/p5r-phantom");
    QDir().mkpath(stateDir);
    m_statePath = stateDir + QStringLiteral("/state.json");

    m_deadlineDate = QDate::currentDate().addDays(14).toString(Qt::ISODate);
    loadState();

    connectHyprEvents();
    pollHyprState();
    pollBattery();
    pollVolume(false);
    pollBrightness(false);
    pollVitals();
    pollMedia();

    connect(&m_batTimer, &QTimer::timeout, this, &P5RBridge::pollBattery);
    m_batTimer.start(8000);

    connect(&m_volTimer, &QTimer::timeout, this, [this]() { pollVolume(false); });
    m_volTimer.start(2000);

    connect(&m_vitalsTimer, &QTimer::timeout, this, &P5RBridge::pollVitals);
    m_vitalsTimer.start(1000);

    connect(&m_mediaTimer, &QTimer::timeout, this, &P5RBridge::pollMedia);
    m_mediaTimer.start(1400);

    m_hyprDebounce.setSingleShot(true);
    m_hyprDebounce.setInterval(45);
    connect(&m_hyprDebounce, &QTimer::timeout, this, &P5RBridge::pollHyprState);

    startIpcServer();
    startNotifWatcher();
}

P5RBridge::~P5RBridge() {
    if (m_ipcServer) m_ipcServer->close();
    if (m_notifProc) { m_notifProc->kill(); m_notifProc->waitForFinished(200); }
}

void P5RBridge::loadState() {
    QFile f(m_statePath);
    if (!f.open(QIODevice::ReadOnly)) return;
    const QJsonObject obj = QJsonDocument::fromJson(f.readAll()).object();
    const QString edge = obj.value(QStringLiteral("barEdge")).toString(QStringLiteral("top"));
    if (edge == QLatin1String("top") || edge == QLatin1String("left") || edge == QLatin1String("right")) {
        m_barEdge = edge;
    }
    m_sfxEnabled = obj.value(QStringLiteral("sfxEnabled")).toBool(true);
    m_stealthMode = obj.value(QStringLiteral("stealthMode")).toBool(false);
    m_sceneIndex = qBound(0, obj.value(QStringLiteral("sceneIndex")).toInt(0), 2);
    const QString dTitle = obj.value(QStringLiteral("deadlineTitle")).toString();
    const QString dDate = obj.value(QStringLiteral("deadlineDate")).toString();
    if (!dTitle.isEmpty()) m_deadlineTitle = dTitle;
    if (QDate::fromString(dDate, Qt::ISODate).isValid()) m_deadlineDate = dDate;
}

void P5RBridge::saveState() {
    QJsonObject obj;
    obj.insert(QStringLiteral("barEdge"), m_barEdge);
    obj.insert(QStringLiteral("sfxEnabled"), m_sfxEnabled);
    obj.insert(QStringLiteral("stealthMode"), m_stealthMode);
    obj.insert(QStringLiteral("sceneIndex"), m_sceneIndex);
    obj.insert(QStringLiteral("deadlineTitle"), m_deadlineTitle);
    obj.insert(QStringLiteral("deadlineDate"), m_deadlineDate);
    QFile f(m_statePath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        f.write(QJsonDocument(obj).toJson(QJsonDocument::Indented));
    }
}

QString P5RBridge::palaceNameFor(int wsId) const {
    switch (wsId) {
        case 1: return QStringLiteral("LEBLANC");
        case 2: return QStringLiteral("SHIBUYA");
        case 3: return QStringLiteral("MEMENTOS");
        case 4: return QStringLiteral("VELVET");
        case 5: return QStringLiteral("PALACE");
        case 6: return QStringLiteral("SHUJIN");
        case 7: return QStringLiteral("KICHIJOJI");
        case 8: return QStringLiteral("HIDEOUT");
        case 9: return QStringLiteral("AKIHABARA");
        default: return QStringLiteral("METAVERSE");
    }
}

QString P5RBridge::activePalaceName() const {
    return palaceNameFor(m_activeWorkspace);
}

QString P5RBridge::activePalaceAccent() const {
    switch (m_activeWorkspace) {
        case 2: return QStringLiteral("#e6005c"); // Panther Magenta
        case 3: return QStringLiteral("#f7c948"); // Mementos Gold
        case 4: return QStringLiteral("#2563eb"); // Velvet Room Blue
        case 5: return QStringLiteral("#e60012"); // Palace Crimson
        case 6: return QStringLiteral("#ff4d79"); // Shujin Rose
        case 7: return QStringLiteral("#00d4ff"); // Kichijoji Neon
        default: return QStringLiteral("#e60012"); // Leblanc Crimson
    }
}

void P5RBridge::applyPalaceBorderAccent(int wsId) {
    if (wsId == m_lastBorderWs) return;
    m_lastBorderWs = wsId;
    QString grad;
    switch (wsId) {
        case 2: grad = QStringLiteral("rgb(e6005c) rgb(fafafa) rgb(f7c948) rgb(e60012) -14deg"); break;
        case 3: grad = QStringLiteral("rgb(f7c948) rgb(fafafa) rgb(e60012) -14deg"); break;
        case 4: grad = QStringLiteral("rgb(2563eb) rgb(fafafa) rgb(00d4ff) rgb(f7c948) -14deg"); break;
        case 7: grad = QStringLiteral("rgb(00d4ff) rgb(fafafa) rgb(e6005c) -14deg"); break;
        default: grad = QStringLiteral("rgb(e60012) rgb(fafafa) rgb(f7c948) rgb(e6005c) -14deg"); break;
    }
    QProcess::startDetached(QStringLiteral("hyprctl"), {
        QStringLiteral("keyword"), QStringLiteral("general:col.active_border"), grad
    });
}

void P5RBridge::startIpcServer() {
    QString runtimeDir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (runtimeDir.isEmpty()) runtimeDir = QStringLiteral("/tmp");
    const QString sockPath = runtimeDir + QStringLiteral("/p5r-phantom.sock");
    QLocalServer::removeServer(sockPath);

    m_ipcServer = new QLocalServer(this);
    if (!m_ipcServer->listen(sockPath)) return;

    connect(m_ipcServer, &QLocalServer::newConnection, this, [this]() {
        while (QLocalSocket *sock = m_ipcServer->nextPendingConnection()) {
            connect(sock, &QLocalSocket::readyRead, sock, [this, sock]() {
                const QString raw = QString::fromUtf8(sock->readAll()).trimmed();
                if (!raw.isEmpty()) {
                    if (raw == QLatin1String("bar-flip")) {
                        cycleBarEdge();
                    } else if (raw.startsWith(QLatin1String("bar-edge "))) {
                        setBarEdge(raw.mid(9).trimmed());
                    } else if (raw == QLatin1String("scene-next")) {
                        cycleScene();
                    } else if (raw == QLatin1String("stealth")) {
                        toggleStealth();
                    } else if (raw == QLatin1String("sfx-toggle")) {
                        toggleSfx();
                    } else if (raw == QLatin1String("vol-up")) {
                        volumeUp();
                    } else if (raw == QLatin1String("vol-down")) {
                        volumeDown();
                    } else if (raw == QLatin1String("vol-mute")) {
                        volumeToggleMute();
                    } else if (raw == QLatin1String("bright-up")) {
                        brightnessUp();
                    } else if (raw == QLatin1String("bright-down")) {
                        brightnessDown();
                    } else if (raw.startsWith(QLatin1String("cutin "))) {
                        const QString msg = raw.mid(6).trimmed();
                        playSfx(QStringLiteral("slash"));
                        emit cutInRequested(msg.toUpper(), QStringLiteral("PHANTOM ALERT"));
                    } else if (raw.startsWith(QLatin1String("notify "))) {
                        const QString rest = raw.mid(7).trimmed();
                        const QStringList p = rest.split(QLatin1Char('|'));
                        const QString snd = p.value(0, QStringLiteral("PHANTOM")).trimmed();
                        const QString sum = p.value(1, rest).trimmed();
                        const QString bdy = p.value(2).trimmed();
                        playSfx(QStringLiteral("snap"));
                        emit toastRequested(snd, sum, bdy);
                    } else {
                        emit ipcCommand(raw);
                    }
                }
                sock->write("ok\n");
                sock->flush();
                sock->disconnectFromServer();
            });
            connect(sock, &QLocalSocket::disconnected, sock, &QObject::deleteLater);
        }
    });
}

void P5RBridge::startNotifWatcher() {
    // Lightweight passive D-Bus mirror so real app notifications appear as P5R comic speech bubbles!
    m_notifProc = new QProcess(this);
    connect(m_notifProc, &QProcess::readyReadStandardOutput, this, [this]() {
        m_notifBuf.append(QString::fromUtf8(m_notifProc->readAllStandardOutput()));
        // Process complete Notify blocks when a new method call header arrives or buffer settles
        const QString marker = QStringLiteral("member=Notify");
        int idx = m_notifBuf.indexOf(marker);
        while (idx != -1) {
            int nextIdx = m_notifBuf.indexOf(marker, idx + marker.size());
            // Extract strings from current Notify block if enough lines arrived
            QString block = (nextIdx != -1) ? m_notifBuf.mid(idx, nextIdx - idx) : m_notifBuf.mid(idx);
            static QRegularExpression strRe(QStringLiteral("string \"([^\"]*)\""));
            QRegularExpressionMatchIterator it = strRe.globalMatch(block);
            QStringList strs;
            while (it.hasNext()) {
                strs.append(it.next().captured(1));
                if (strs.size() >= 4) break;
            }
            if (strs.size() >= 4) {
                const QString app = strs[0].isEmpty() ? QStringLiteral("SYSTEM") : strs[0].toUpper();
                const QString summary = strs[2];
                const QString body = strs[3];
                if (!summary.isEmpty()) {
                    emit toastRequested(app, summary, body);
                }
                if (nextIdx != -1) {
                    m_notifBuf = m_notifBuf.mid(nextIdx);
                    idx = 0;
                } else {
                    m_notifBuf.clear();
                    break;
                }
            } else {
                break;
            }
        }
        if (m_notifBuf.size() > 16384) m_notifBuf.clear();
    });
    m_notifProc->start(QStringLiteral("dbus-monitor"), {
        QStringLiteral("--session"),
        QStringLiteral("type='method_call',interface='org.freedesktop.Notifications',member='Notify'")
    });
}

QString P5RBridge::sceneName() const {
    switch (m_sceneIndex) {
        case 1: return QStringLiteral("PANTHER ART");
        case 2: return QStringLiteral("METAVERSE MOON");
        default: return QStringLiteral("THE LOVERS · P5R");
    }
}

void P5RBridge::setBarEdge(const QString &edge) {
    if (edge != QLatin1String("top") && edge != QLatin1String("left") && edge != QLatin1String("right")) return;
    if (m_barEdge == edge) return;
    m_barEdge = edge;
    saveState();
    emit barEdgeChanged();
    playSfx(QStringLiteral("flip"));
    syncHyprWorkspaceAnim();
    emit cutInRequested(QStringLiteral("BAR -> ") + edge.toUpper(), QStringLiteral("FORMATION SHIFT"));
}

void P5RBridge::cycleBarEdge() {
    if (m_barEdge == QLatin1String("top")) setBarEdge(QStringLiteral("left"));
    else if (m_barEdge == QLatin1String("left")) setBarEdge(QStringLiteral("right"));
    else setBarEdge(QStringLiteral("top"));
}

void P5RBridge::syncHyprWorkspaceAnim() {
    const QString style = (m_barEdge == QLatin1String("top"))
        ? QStringLiteral("workspaces,1,2.6,p5Whip,slidefade 18%")
        : QStringLiteral("workspaces,1,2.6,p5Whip,slidefadevert 18%");
    QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("keyword"), QStringLiteral("animation"), style});
}

void P5RBridge::setSfxEnabled(bool v) {
    if (m_sfxEnabled == v) return;
    m_sfxEnabled = v;
    saveState();
    emit sfxEnabledChanged();
    if (v) playSfx(QStringLiteral("snap"));
}

void P5RBridge::toggleSfx() { setSfxEnabled(!m_sfxEnabled); }

void P5RBridge::setStealthMode(bool v) {
    if (m_stealthMode == v) return;
    m_stealthMode = v;
    saveState();
    emit stealthModeChanged();
    emit animationsActiveChanged();
    applyStealthToMpvpaper();
    playSfx(QStringLiteral("slash"));
    emit cutInRequested(v ? QStringLiteral("STEALTH MODE") : QStringLiteral("SHOWTIME LIVE"),
                        v ? QStringLiteral("MAX PERFORMANCE · ZERO IDLE GPU") : QStringLiteral("LIVE ANIMATIONS ENGAGED"));
}

void P5RBridge::toggleStealth() { setStealthMode(!m_stealthMode); }

void P5RBridge::cycleScene() {
    m_sceneIndex = (m_sceneIndex + 1) % 3;
    saveState();
    emit sceneChanged();
    applySceneWallpaper();
    playSfx(QStringLiteral("slash"));
    emit cutInRequested(sceneName(), QStringLiteral("PALACE SHIFT"));
}

void P5RBridge::applySceneWallpaper() {
    const QString home = QDir::homePath();
    QString still, video;
    if (m_sceneIndex == 1) {
        still = home + QStringLiteral("/Pictures/P5R-Phantom/Panther-Comic.jpg");
        video = home + QStringLiteral("/Videos/P5R-Phantom/Panther-Comic.mp4");
    } else if (m_sceneIndex == 2) {
        still = home + QStringLiteral("/Pictures/P5R-Phantom/Metaverse-Tokyo.jpg");
        video = home + QStringLiteral("/Videos/P5R-Phantom/Metaverse-Tokyo.mp4");
    } else {
        still = home + QStringLiteral("/Pictures/P5R-Phantom/Panther-Pin2-HD.jpg");
        video = home + QStringLiteral("/Videos/P5R-Phantom/Panther-Pin2-HD.mp4");
    }
    if (QFileInfo::exists(still)) {
        QProcess::startDetached(QStringLiteral("noctalia"), {QStringLiteral("msg"), QStringLiteral("wallpaper-set"), still});
    }
    if (!m_stealthMode && QFileInfo::exists(video)) {
        QProcess::startDetached(QStringLiteral("python3"), {m_themeDir + QStringLiteral("/scene-switch.py"), video});
    }
}

void P5RBridge::applyStealthToMpvpaper() {
    QProcess::startDetached(QStringLiteral("python3"), {
        m_themeDir + QStringLiteral("/scene-switch.py"),
        m_stealthMode ? QStringLiteral("--pause") : QStringLiteral("--resume")
    });
}

void P5RBridge::playSfx(const QString &name) {
    if (!m_sfxEnabled) return;
    const QString wav = m_themeDir + QStringLiteral("/assets/sfx/") + name + QStringLiteral(".wav");
    if (QFileInfo::exists(wav)) {
        QProcess::startDetached(QStringLiteral("pw-play"), {QStringLiteral("--volume=0.55"), wav});
    }
}

int P5RBridge::daysUntilDeadline() const {
    const QDate target = QDate::fromString(m_deadlineDate, Qt::ISODate);
    if (!target.isValid()) return 0;
    return qMax(0, int(QDate::currentDate().daysTo(target)));
}

void P5RBridge::setDeadline(const QString &title, const QString &isoDate) {
    if (!title.trimmed().isEmpty()) m_deadlineTitle = title.trimmed().toUpper();
    if (QDate::fromString(isoDate.trimmed(), Qt::ISODate).isValid()) m_deadlineDate = isoDate.trimmed();
    saveState();
    emit deadlineChanged();
    playSfx(QStringLiteral("snap"));
    emit cutInRequested(QStringLiteral("CALLING CARD SET"), m_deadlineTitle);
}

void P5RBridge::connectHyprEvents() {
    QString runtimeDir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    m_hyprSig = qEnvironmentVariable("HYPRLAND_INSTANCE_SIGNATURE");
    if (m_hyprSig.isEmpty() && !runtimeDir.isEmpty()) {
        QDir hyprDir(runtimeDir + QStringLiteral("/hypr"));
        const QStringList dirs = hyprDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        if (!dirs.isEmpty()) m_hyprSig = dirs.first();
    }
    if (m_hyprSig.isEmpty() || runtimeDir.isEmpty()) return;

    const QString sock2 = runtimeDir + QStringLiteral("/hypr/") + m_hyprSig + QStringLiteral("/.socket2.sock");
    m_hyprSock = new QLocalSocket(this);
    connect(m_hyprSock, &QLocalSocket::readyRead, this, [this]() {
        const QByteArray data = m_hyprSock->readAll();
        if (data.contains("workspace") || data.contains("window") || data.contains("fullscreen") ||
            data.contains("floating") || data.contains("focusedmon") || data.contains("activewindow")) {
            m_hyprDebounce.start();
        }
    });
    m_hyprSock->connectToServer(sock2);
}

void P5RBridge::pollHyprState() {
    const QString runtimeDir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    const QByteArray wsData = hyprQuery(runtimeDir, m_hyprSig, "j/activeworkspace");
    const QByteArray wssData = hyprQuery(runtimeDir, m_hyprSig, "j/workspaces");
    const QByteArray winData = hyprQuery(runtimeDir, m_hyprSig, "j/activewindow");
    const QByteArray clData = hyprQuery(runtimeDir, m_hyprSig, "j/clients");

    int activeWs = m_activeWorkspace;
    if (!wsData.isEmpty()) {
        activeWs = QJsonDocument::fromJson(wsData).object().value(QStringLiteral("id")).toInt(activeWs);
    }

    QVariantList occ;
    if (!wssData.isEmpty()) {
        const QJsonArray arr = QJsonDocument::fromJson(wssData).array();
        for (const QJsonValue &v : arr) {
            const QJsonObject o = v.toObject();
            const int id = o.value(QStringLiteral("id")).toInt(-1);
            const int cnt = o.value(QStringLiteral("windows")).toInt(0);
            if (id >= 1 && id <= 10 && cnt > 0) occ.append(id);
        }
    }

    QString title, cls;
    if (!winData.isEmpty()) {
        const QJsonObject wObj = QJsonDocument::fromJson(winData).object();
        title = wObj.value(QStringLiteral("title")).toString();
        cls = wObj.value(QStringLiteral("class")).toString();
    }

    bool visible = true;
    if (!clData.isEmpty()) {
        const QJsonArray clients = QJsonDocument::fromJson(clData).array();
        for (const QJsonValue &val : clients) {
            const QJsonObject c = val.toObject();
            const int cws = c.value(QStringLiteral("workspace")).toObject().value(QStringLiteral("id")).toInt(-999);
            if (cws != activeWs) continue;
            if (c.value(QStringLiteral("hidden")).toBool(false)) continue;
            const bool floating = c.value(QStringLiteral("floating")).toBool(false);
            const int fs = c.value(QStringLiteral("fullscreen")).toInt(0);
            if (!floating || fs > 0) {
                visible = false;
                break;
            }
        }
    }

    if (activeWs != m_activeWorkspace || occ != m_occupiedWorkspaces ||
        title != m_activeWindowTitle || cls != m_activeWindowClass) {
        const bool wsChanged = (activeWs != m_activeWorkspace);
        m_activeWorkspace = activeWs;
        m_occupiedWorkspaces = occ;
        m_activeWindowTitle = title;
        m_activeWindowClass = cls;
        if (wsChanged) applyPalaceBorderAccent(activeWs);
        emit hyprChanged();
    }

    if (visible != m_desktopVisible) {
        m_desktopVisible = visible;
        emit animationsActiveChanged();
    }
}

void P5RBridge::switchWorkspace(int id) {
    playSfx(QStringLiteral("snap"));
    QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("dispatch"), QStringLiteral("workspace"), QString::number(id)});
}

void P5RBridge::focusWindow(const QString &address) {
    playSfx(QStringLiteral("snap"));
    QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("dispatch"), QStringLiteral("focuswindow"), QStringLiteral("address:") + address});
}

void P5RBridge::refreshWindows() {
    const QString runtimeDir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    const QByteArray clData = hyprQuery(runtimeDir, m_hyprSig, "j/clients");
    QVariantList list;
    const QJsonArray arr = QJsonDocument::fromJson(clData).array();
    for (const QJsonValue &v : arr) {
        const QJsonObject c = v.toObject();
        const QString title = c.value(QStringLiteral("title")).toString();
        const QString cls = c.value(QStringLiteral("class")).toString();
        if (title.isEmpty() && cls.isEmpty()) continue;
        const int wsId = c.value(QStringLiteral("workspace")).toObject().value(QStringLiteral("id")).toInt(1);
        QVariantMap m;
        m.insert(QStringLiteral("address"), c.value(QStringLiteral("address")).toString());
        m.insert(QStringLiteral("title"), title.isEmpty() ? cls : title);
        m.insert(QStringLiteral("cls"), cls);
        m.insert(QStringLiteral("workspace"), wsId);
        m.insert(QStringLiteral("palace"), palaceNameFor(wsId));
        list.append(m);
    }
    m_openWindows = list;
    emit windowsChanged();
}

void P5RBridge::refreshApps() {
    QStringList dirs = {
        QDir::homePath() + QStringLiteral("/.local/share/applications"),
        QDir::homePath() + QStringLiteral("/.local/share/flatpak/exports/share/applications"),
        QStringLiteral("/var/lib/flatpak/exports/share/applications"),
        QStringLiteral("/usr/local/share/applications"),
        QStringLiteral("/usr/share/applications")
    };
    const QString xdgData = qEnvironmentVariable("XDG_DATA_DIRS");
    for (const QString &base : xdgData.split(QLatin1Char(':'), Qt::SkipEmptyParts)) {
        const QString appDir = base + QStringLiteral("/applications");
        if (!dirs.contains(appDir)) dirs.append(appDir);
    }

    QVariantList list;
    QSet<QString> seen;
    static const QRegularExpression flatpakFwd(QStringLiteral("\\s+@@u?\\s+%[fFuU]\\s+@@"));
    static const QRegularExpression flatpakFlag(QStringLiteral("\\s+--file-forwarding\\b"));
    static const QRegularExpression fieldCode(QStringLiteral("\\s+%[fFuUdDnNickvm]"));
    static const QRegularExpression trailingDash(QStringLiteral("\\s+--\\s*$"));

    for (const QString &dirPath : dirs) {
        QDir d(dirPath);
        if (!d.exists()) continue;
        for (const QString &fn : d.entryList({QStringLiteral("*.desktop")}, QDir::Files | QDir::Readable)) {
            QFile f(d.absoluteFilePath(fn));
            if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) continue;
            bool inEntry = false, noDisplay = false, hidden = false, isApp = true;
            QString name, genericName, comment, keywords, execCmd, cats;
            while (!f.atEnd()) {
                const QString line = QString::fromUtf8(f.readLine()).trimmed();
                if (line.startsWith(QLatin1Char('['))) { inEntry = (line == QLatin1String("[Desktop Entry]")); continue; }
                if (!inEntry) continue;
                if (line.startsWith(QLatin1String("NoDisplay=true"))) noDisplay = true;
                else if (line.startsWith(QLatin1String("Hidden=true"))) hidden = true;
                else if (line.startsWith(QLatin1String("Type=")) && line != QLatin1String("Type=Application")) isApp = false;
                else if (line.startsWith(QLatin1String("Name=")) && name.isEmpty()) name = line.mid(5);
                else if (line.startsWith(QLatin1String("GenericName=")) && genericName.isEmpty()) genericName = line.mid(12);
                else if (line.startsWith(QLatin1String("Comment=")) && comment.isEmpty()) comment = line.mid(8);
                else if (line.startsWith(QLatin1String("Keywords=")) && keywords.isEmpty()) keywords = line.mid(9);
                else if (line.startsWith(QLatin1String("Exec=")) && execCmd.isEmpty()) execCmd = line.mid(5);
                else if (line.startsWith(QLatin1String("Categories="))) cats = line.mid(11);
            }
            if (!isApp || noDisplay || hidden || name.isEmpty() || execCmd.isEmpty()) continue;
            const QString key = name.toLower();
            if (seen.contains(key)) continue;
            seen.insert(key);

            execCmd.remove(flatpakFwd);
            execCmd.remove(flatpakFlag);
            execCmd.remove(fieldCode);
            execCmd.remove(trailingDash);

            QVariantMap item;
            item.insert(QStringLiteral("name"), name);
            item.insert(QStringLiteral("genericName"), genericName);
            item.insert(QStringLiteral("comment"), comment.isEmpty() ? genericName : comment);
            item.insert(QStringLiteral("keywords"), keywords);
            item.insert(QStringLiteral("exec"), execCmd.trimmed());
            item.insert(QStringLiteral("category"), cats.section(QLatin1Char(';'), 0, 0));
            list.append(item);
        }
    }
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("name")).toString().toLower() <
               b.toMap().value(QStringLiteral("name")).toString().toLower();
    });
    m_apps = list;
    emit appsChanged();
}

void P5RBridge::launchApp(const QString &execLine) {
    playSfx(QStringLiteral("slash"));
    QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), execLine});
}

void P5RBridge::pollBattery() {
    QDir ps(QStringLiteral("/sys/class/power_supply"));
    const QStringList entries = ps.entryList({QStringLiteral("BAT*")}, QDir::Dirs | QDir::NoDotAndDotDot);
    if (entries.isEmpty()) return;

    const QString base = ps.absoluteFilePath(entries.first());
    QFile capF(base + QStringLiteral("/capacity"));
    QFile stF(base + QStringLiteral("/status"));
    int pct = m_batPercent;
    bool chg = m_batCharging;
    if (capF.open(QIODevice::ReadOnly)) pct = QString::fromUtf8(capF.readAll()).trimmed().toInt();
    if (stF.open(QIODevice::ReadOnly)) {
        const QString st = QString::fromUtf8(stF.readAll()).trimmed();
        chg = (st == QLatin1String("Charging") || st == QLatin1String("Full"));
    }

    if (m_batKnown && chg != m_batCharging) {
        playSfx(QStringLiteral("slash"));
        emit cutInRequested(chg ? QStringLiteral("SP RECHARGING!!") : QStringLiteral("ON BATTERY"),
                            QString::number(pct) + QStringLiteral("% HP REMAINING"));
    }
    m_batKnown = true;

    if (pct != m_batPercent || chg != m_batCharging) {
        m_batPercent = pct;
        m_batCharging = chg;
        emit batteryChanged();
    }
}

void P5RBridge::pollVolume(bool emitOsd) {
    auto *p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, emitOsd](int, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(p->readAllStandardOutput()).trimmed();
        p->deleteLater();
        if (out.startsWith(QLatin1String("Volume:"))) {
            const bool muted = out.contains(QLatin1String("MUTED"));
            const QStringList parts = out.split(QLatin1Char(' '), Qt::SkipEmptyParts);
            int pct = m_volPercent;
            if (parts.size() >= 2) pct = qRound(parts[1].toDouble() * 100.0);
            pct = qBound(0, pct, 150);
            if (pct != m_volPercent || muted != m_volMuted) {
                m_volPercent = pct;
                m_volMuted = muted;
                emit volumeChanged();
            }
            if (emitOsd) emit osdRequested(QStringLiteral("volume"), m_volPercent, m_volMuted);
        }
    });
    p->start(QStringLiteral("wpctl"), {QStringLiteral("get-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@")});
}

void P5RBridge::volumeUp() {
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("-l"), QStringLiteral("1.5"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QStringLiteral("5%+")});
    QTimer::singleShot(70, this, [this]() { pollVolume(true); });
}

void P5RBridge::volumeDown() {
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QStringLiteral("5%-")});
    QTimer::singleShot(70, this, [this]() { pollVolume(true); });
}

void P5RBridge::volumeToggleMute() {
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-mute"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QStringLiteral("toggle")});
    QTimer::singleShot(70, this, [this]() { pollVolume(true); });
}

void P5RBridge::setVolume(int pct) {
    pct = qBound(0, pct, 150);
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QString::number(pct) + QStringLiteral("%")});
    m_volPercent = pct;
    emit volumeChanged();
    emit osdRequested(QStringLiteral("volume"), m_volPercent, m_volMuted);
}

void P5RBridge::pollBrightness(bool emitOsd) {
    auto *p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, emitOsd](int, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(p->readAllStandardOutput()).trimmed();
        p->deleteLater();
        const QStringList lines = out.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
        if (lines.size() >= 2) {
            const double cur = lines[0].toDouble();
            const double maxv = qMax(1.0, lines[1].toDouble());
            const int pct = qBound(1, int(qRound((cur / maxv) * 100.0)), 100);
            if (pct != m_brightPercent) {
                m_brightPercent = pct;
                emit brightnessChanged();
            }
            if (emitOsd) emit osdRequested(QStringLiteral("brightness"), m_brightPercent, false);
        }
    });
    p->start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), QStringLiteral("brightnessctl g; brightnessctl m")});
}

void P5RBridge::brightnessUp() {
    QProcess::startDetached(QStringLiteral("brightnessctl"), {QStringLiteral("set"), QStringLiteral("+5%")});
    QTimer::singleShot(70, this, [this]() { pollBrightness(true); });
}

void P5RBridge::brightnessDown() {
    QProcess::startDetached(QStringLiteral("brightnessctl"), {QStringLiteral("set"), QStringLiteral("5%-")});
    QTimer::singleShot(70, this, [this]() { pollBrightness(true); });
}

void P5RBridge::setBrightness(int pct) {
    pct = qBound(5, pct, 100);
    QProcess::startDetached(QStringLiteral("brightnessctl"), {QStringLiteral("set"), QString::number(pct) + QStringLiteral("%")});
    m_brightPercent = pct;
    emit brightnessChanged();
    emit osdRequested(QStringLiteral("brightness"), m_brightPercent, false);
}

void P5RBridge::refreshControlCenter() {
    pollVolume(false);
    pollBrightness(false);

    // Power profile
    auto *pp = new QProcess(this);
    connect(pp, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, pp](int, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(pp->readAllStandardOutput()).trimmed();
        pp->deleteLater();
        if (!out.isEmpty()) { m_powerProfile = out; emit controlChanged(); }
    });
    pp->start(QStringLiteral("powerprofilesctl"), {QStringLiteral("get")});

    // Wi-Fi state & top networks
    auto *wf = new QProcess(this);
    connect(wf, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, wf](int, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(wf->readAllStandardOutput()).trimmed();
        wf->deleteLater();
        const QStringList lines = out.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
        if (!lines.isEmpty()) m_wifiEnabled = (lines[0].trimmed() == QLatin1String("enabled"));
        QVariantList list;
        QSet<QString> seen;
        for (int i = 1; i < lines.size(); ++i) {
            const QStringList p = lines[i].split(QLatin1Char(':'));
            if (p.size() < 3) continue;
            const bool act = (p[0] == QLatin1String("yes"));
            const QString ssid = p[1].trimmed();
            if (ssid.isEmpty() || seen.contains(ssid)) continue;
            seen.insert(ssid);
            QVariantMap m;
            m.insert(QStringLiteral("active"), act);
            m.insert(QStringLiteral("ssid"), ssid);
            m.insert(QStringLiteral("signal"), p[2].toInt());
            list.append(m);
            if (list.size() >= 5) break;
        }
        m_wifiNetworks = list;
        emit controlChanged();
    });
    wf->start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), QStringLiteral("nmcli radio wifi; nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list 2>/dev/null | head -n 12")});

    // Bluetooth state & paired devices
    auto *bt = new QProcess(this);
    connect(bt, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, bt](int, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(bt->readAllStandardOutput());
        bt->deleteLater();
        m_btEnabled = out.contains(QLatin1String("Powered: yes"));
        QVariantList devs;
        for (const QString &line : out.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            if (!line.startsWith(QLatin1String("Device "))) continue;
            const int sp = line.indexOf(QLatin1Char(' '), 7);
            if (sp < 0) continue;
            QVariantMap d;
            d.insert(QStringLiteral("mac"), line.mid(7, sp - 7));
            d.insert(QStringLiteral("name"), line.mid(sp + 1).trimmed());
            devs.append(d);
            if (devs.size() >= 4) break;
        }
        m_btDevices = devs;
        emit controlChanged();
    });
    bt->start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), QStringLiteral("bluetoothctl show 2>/dev/null; bluetoothctl devices Paired 2>/dev/null")});
}

void P5RBridge::toggleWifi() {
    playSfx(QStringLiteral("snap"));
    m_wifiEnabled = !m_wifiEnabled;
    QProcess::startDetached(QStringLiteral("nmcli"), {QStringLiteral("radio"), QStringLiteral("wifi"), m_wifiEnabled ? QStringLiteral("on") : QStringLiteral("off")});
    emit controlChanged();
    QTimer::singleShot(1200, this, &P5RBridge::refreshControlCenter);
}

void P5RBridge::connectWifi(const QString &ssid) {
    playSfx(QStringLiteral("slash"));
    QProcess::startDetached(QStringLiteral("nmcli"), {QStringLiteral("dev"), QStringLiteral("wifi"), QStringLiteral("connect"), ssid});
    emit toastRequested(QStringLiteral("METAVERSE NET"), QStringLiteral("LINKING: ") + ssid, QStringLiteral("Establishing Phantom signal..."));
    QTimer::singleShot(2500, this, &P5RBridge::refreshControlCenter);
}

void P5RBridge::toggleBluetooth() {
    playSfx(QStringLiteral("snap"));
    m_btEnabled = !m_btEnabled;
    QProcess::startDetached(QStringLiteral("bluetoothctl"), {QStringLiteral("power"), m_btEnabled ? QStringLiteral("on") : QStringLiteral("off")});
    emit controlChanged();
    QTimer::singleShot(1000, this, &P5RBridge::refreshControlCenter);
}

void P5RBridge::connectBluetooth(const QString &mac) {
    playSfx(QStringLiteral("slash"));
    QProcess::startDetached(QStringLiteral("bluetoothctl"), {QStringLiteral("connect"), mac});
    emit toastRequested(QStringLiteral("BLUETOOTH"), QStringLiteral("CONNECTING DEVICE"), mac);
}

void P5RBridge::setPowerProfile(const QString &profile) {
    playSfx(QStringLiteral("flip"));
    m_powerProfile = profile;
    QProcess::startDetached(QStringLiteral("powerprofilesctl"), {QStringLiteral("set"), profile});
    emit controlChanged();
    emit cutInRequested(profile.toUpper(), QStringLiteral("POWER STANCE"));
}

void P5RBridge::toggleShader(int index) {
    playSfx(QStringLiteral("slash"));
    if (m_activeShader == index) {
        m_activeShader = -1;
        QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("keyword"), QStringLiteral("decoration:screen_shader"), QStringLiteral("[[EMPTY]]")});
        emit cutInRequested(QStringLiteral("SHADER OFF"), QStringLiteral("REAL WORLD VISION"));
    } else {
        QString file;
        QString label;
        if (index == 0) { file = QStringLiteral("leblanc-warmth.glsl"); label = QStringLiteral("LEBLANC WARMTH"); }
        else if (index == 1) { file = QStringLiteral("metaverse-crimson.glsl"); label = QStringLiteral("METAVERSE CRIMSON"); }
        else { file = QStringLiteral("manga-noir.glsl"); label = QStringLiteral("MANGA NOIR"); }
        m_activeShader = index;
        QProcess::startDetached(QStringLiteral("hyprctl"), {
            QStringLiteral("keyword"), QStringLiteral("decoration:screen_shader"),
            m_themeDir + QStringLiteral("/shaders/") + file
        });
        emit cutInRequested(label, QStringLiteral("THIRD EYE ENGAGED"));
    }
    emit controlChanged();
}

void P5RBridge::pollVitals() {
    QFile sf(QStringLiteral("/proc/stat"));
    if (sf.open(QIODevice::ReadOnly)) {
        const QString line = QString::fromUtf8(sf.readLine()).trimmed();
        const QStringList parts = line.split(QLatin1Char(' '), Qt::SkipEmptyParts);
        if (parts.size() >= 6) {
            qint64 idle = parts[4].toLongLong() + parts[5].toLongLong();
            qint64 total = 0;
            for (int i = 1; i < parts.size(); ++i) total += parts[i].toLongLong();
            if (m_prevTotal > 0 && total > m_prevTotal) {
                m_cpuPercent = qBound(0, int(qRound((1.0 - double(idle - m_prevIdle) / double(total - m_prevTotal)) * 100.0)), 100);
            }
            m_prevIdle = idle;
            m_prevTotal = total;
        }
    }

    QFile mf(QStringLiteral("/proc/meminfo"));
    if (mf.open(QIODevice::ReadOnly)) {
        qint64 memTotal = 0, memAvail = 0;
        while (!mf.atEnd()) {
            const QString line = QString::fromUtf8(mf.readLine());
            if (line.startsWith(QLatin1String("MemTotal:"))) memTotal = line.split(QLatin1Char(' '), Qt::SkipEmptyParts).value(1).toLongLong();
            else if (line.startsWith(QLatin1String("MemAvailable:"))) memAvail = line.split(QLatin1Char(' '), Qt::SkipEmptyParts).value(1).toLongLong();
        }
        if (memTotal > 0) {
            m_ramPercent = qBound(0, int(qRound(double(memTotal - memAvail) * 100.0 / double(memTotal))), 100);
            m_memText = QString::asprintf("%.1fG", double(memTotal - memAvail) / 1048576.0);
        }
    }

    QDir tz(QStringLiteral("/sys/class/thermal"));
    for (const QString &z : tz.entryList({QStringLiteral("thermal_zone*")}, QDir::Dirs)) {
        QFile tf(tz.absoluteFilePath(z + QStringLiteral("/type")));
        if (tf.open(QIODevice::ReadOnly)) {
            const QString tname = QString::fromUtf8(tf.readAll()).trimmed();
            if (tname.contains(QLatin1String("pkg")) || tname.contains(QLatin1String("x86_pkg")) || tname.contains(QLatin1String("coretemp"))) {
                QFile vf(tz.absoluteFilePath(z + QStringLiteral("/temp")));
                if (vf.open(QIODevice::ReadOnly)) {
                    m_cpuTemp = QString::fromUtf8(vf.readAll()).trimmed().toInt() / 1000;
                    break;
                }
            }
        }
    }

    bool up = false;
    QDir netDir(QStringLiteral("/sys/class/net"));
    for (const QString &iface : netDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        if (iface == QLatin1String("lo") || iface.startsWith(QLatin1String("docker")) || iface.startsWith(QLatin1String("virbr"))) continue;
        QFile of(netDir.absoluteFilePath(iface + QStringLiteral("/operstate")));
        if (of.open(QIODevice::ReadOnly) && QString::fromUtf8(of.readAll()).trimmed() == QLatin1String("up")) {
            up = true;
            m_netSsid = iface.startsWith(QLatin1String("wl")) ? QStringLiteral("WIFI") : QStringLiteral("ETH");
            break;
        }
    }
    m_netConnected = up;
    if (!up) m_netSsid = QStringLiteral("OFF");

    emit vitalsChanged();
}

void P5RBridge::pollMedia() {
    auto bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) return;
    QDBusReply<QStringList> names = bus.interface()->registeredServiceNames();
    if (!names.isValid()) return;

    QString chosen, firstFound;
    for (const QString &svc : names.value()) {
        if (!svc.startsWith(QLatin1String("org.mpris.MediaPlayer2."))) continue;
        if (firstFound.isEmpty()) firstFound = svc;
        QDBusInterface props(svc, QStringLiteral("/org/mpris/MediaPlayer2"),
                             QStringLiteral("org.freedesktop.DBus.Properties"), bus);
        QDBusReply<QVariant> st = props.call(QStringLiteral("Get"),
                                             QStringLiteral("org.mpris.MediaPlayer2.Player"),
                                             QStringLiteral("PlaybackStatus"));
        if (st.isValid() && st.value().toString() == QLatin1String("Playing")) {
            chosen = svc;
            break;
        }
    }
    if (chosen.isEmpty()) chosen = firstFound;
    if (chosen.isEmpty()) {
        if (m_hasPlayer) {
            m_hasPlayer = false;
            m_playerService.clear();
            m_trackTitle = QStringLiteral("No Media");
            m_trackArtist.clear();
            m_trackArtUrl.clear();
            m_isPlaying = false;
            emit mediaChanged();
        }
        return;
    }

    QDBusInterface props(chosen, QStringLiteral("/org/mpris/MediaPlayer2"),
                         QStringLiteral("org.freedesktop.DBus.Properties"), bus);
    QDBusReply<QVariantMap> all = props.call(QStringLiteral("GetAll"),
                                             QStringLiteral("org.mpris.MediaPlayer2.Player"));
    if (!all.isValid()) return;

    const QVariantMap map = all.value();
    const bool playing = map.value(QStringLiteral("PlaybackStatus")).toString() == QLatin1String("Playing");
    QVariantMap meta;
    const QVariant mv = map.value(QStringLiteral("Metadata"));
    if (mv.canConvert<QVariantMap>()) meta = mv.toMap();
    else if (mv.canConvert<QDBusArgument>()) mv.value<QDBusArgument>() >> meta;

    QString title = meta.value(QStringLiteral("xesam:title")).toString();
    if (title.isEmpty()) title = QStringLiteral("Leblanc Radio");
    QString artist;
    const QVariant av = meta.value(QStringLiteral("xesam:artist"));
    artist = (av.typeId() == QMetaType::QStringList) ? av.toStringList().join(QStringLiteral(", ")) : av.toString();
    const QString artUrl = meta.value(QStringLiteral("mpris:artUrl")).toString();

    m_playerService = chosen;
    if (!m_hasPlayer || title != m_trackTitle || artist != m_trackArtist || artUrl != m_trackArtUrl || playing != m_isPlaying) {
        m_hasPlayer = true;
        m_trackTitle = title;
        m_trackArtist = artist;
        m_trackArtUrl = artUrl;
        m_isPlaying = playing;
        emit mediaChanged();
    }
}

void P5RBridge::mediaToggle() {
    if (m_playerService.isEmpty()) return;
    QDBusInterface iface(m_playerService, QStringLiteral("/org/mpris/MediaPlayer2"),
                         QStringLiteral("org.mpris.MediaPlayer2.Player"), QDBusConnection::sessionBus());
    iface.asyncCall(QStringLiteral("PlayPause"));
    QTimer::singleShot(150, this, &P5RBridge::pollMedia);
}

void P5RBridge::mediaNext() {
    if (m_playerService.isEmpty()) return;
    QDBusInterface iface(m_playerService, QStringLiteral("/org/mpris/MediaPlayer2"),
                         QStringLiteral("org.mpris.MediaPlayer2.Player"), QDBusConnection::sessionBus());
    iface.asyncCall(QStringLiteral("Next"));
    QTimer::singleShot(250, this, &P5RBridge::pollMedia);
}

void P5RBridge::mediaPrevious() {
    if (m_playerService.isEmpty()) return;
    QDBusInterface iface(m_playerService, QStringLiteral("/org/mpris/MediaPlayer2"),
                         QStringLiteral("org.mpris.MediaPlayer2.Player"), QDBusConnection::sessionBus());
    iface.asyncCall(QStringLiteral("Previous"));
    QTimer::singleShot(250, this, &P5RBridge::pollMedia);
}

void P5RBridge::sessionLock() {
    playSfx(QStringLiteral("showtime"));
    QProcess::startDetached(QStringLiteral("noctalia"), {QStringLiteral("msg"), QStringLiteral("session"), QStringLiteral("lock")});
}

void P5RBridge::sessionLogout() {
    playSfx(QStringLiteral("showtime"));
    QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("dispatch"), QStringLiteral("exit")});
}

void P5RBridge::sessionSuspend() {
    playSfx(QStringLiteral("showtime"));
    QProcess::startDetached(QStringLiteral("noctalia"), {QStringLiteral("msg"), QStringLiteral("session"), QStringLiteral("lock_and_suspend")});
}

void P5RBridge::sessionReboot() {
    playSfx(QStringLiteral("showtime"));
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("reboot")});
}

void P5RBridge::sessionShutdown() {
    playSfx(QStringLiteral("showtime"));
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("poweroff")});
}

void P5RBridge::runDetached(const QString &program, const QStringList &args) {
    QProcess::startDetached(program, args);
}
