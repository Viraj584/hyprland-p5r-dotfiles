#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QTimer>
#include <QLocalServer>

class QLocalSocket;
class QProcess;

class P5RBridge : public QObject {
    Q_OBJECT

    // Bar orientation ("top", "left", "right")
    Q_PROPERTY(QString barEdge READ barEdge WRITE setBarEdge NOTIFY barEdgeChanged)

    // SFX, Stealth Mode, Scene
    Q_PROPERTY(bool sfxEnabled READ sfxEnabled WRITE setSfxEnabled NOTIFY sfxEnabledChanged)
    Q_PROPERTY(bool stealthMode READ stealthMode WRITE setStealthMode NOTIFY stealthModeChanged)
    Q_PROPERTY(int sceneIndex READ sceneIndex NOTIFY sceneChanged)
    Q_PROPERTY(QString sceneName READ sceneName NOTIFY sceneChanged)

    // Hyprland Named Palace Workspaces & Active Window
    Q_PROPERTY(int activeWorkspace READ activeWorkspace NOTIFY hyprChanged)
    Q_PROPERTY(QString activePalaceName READ activePalaceName NOTIFY hyprChanged)
    Q_PROPERTY(QString activePalaceAccent READ activePalaceAccent NOTIFY hyprChanged)
    Q_PROPERTY(QVariantList occupiedWorkspaces READ occupiedWorkspaces NOTIFY hyprChanged)
    Q_PROPERTY(QString activeWindowTitle READ activeWindowTitle NOTIFY hyprChanged)
    Q_PROPERTY(QString activeWindowClass READ activeWindowClass NOTIFY hyprChanged)

    // Battery & Power
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY batteryChanged)
    Q_PROPERTY(bool batteryCharging READ batteryCharging NOTIFY batteryChanged)
    Q_PROPERTY(QString batteryString READ batteryString NOTIFY batteryChanged)

    // Audio Volume & Brightness (for P5R Battle-Gauge OSD + Control Center)
    Q_PROPERTY(int volumePercent READ volumePercent NOTIFY volumeChanged)
    Q_PROPERTY(bool volumeMuted READ volumeMuted NOTIFY volumeChanged)
    Q_PROPERTY(int brightnessPercent READ brightnessPercent NOTIFY brightnessChanged)

    // System Vitals
    Q_PROPERTY(int cpuPercent READ cpuPercent NOTIFY vitalsChanged)
    Q_PROPERTY(int ramPercent READ ramPercent NOTIFY vitalsChanged)
    Q_PROPERTY(int cpuTemp READ cpuTemp NOTIFY vitalsChanged)
    Q_PROPERTY(QString memText READ memText NOTIFY vitalsChanged)
    Q_PROPERTY(QString netSsid READ netSsid NOTIFY vitalsChanged)
    Q_PROPERTY(bool netConnected READ netConnected NOTIFY vitalsChanged)

    // Control Center: Wi-Fi, Bluetooth, Power Profile, Hyprland Shaders
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY controlChanged)
    Q_PROPERTY(QVariantList wifiNetworks READ wifiNetworks NOTIFY controlChanged)
    Q_PROPERTY(bool btEnabled READ btEnabled NOTIFY controlChanged)
    Q_PROPERTY(QVariantList btDevices READ btDevices NOTIFY controlChanged)
    Q_PROPERTY(QString powerProfile READ powerProfile NOTIFY controlChanged)
    Q_PROPERTY(int activeShader READ activeShader NOTIFY controlChanged)

    // MPRIS Media (Leblanc Stereo)
    Q_PROPERTY(bool hasPlayer READ hasPlayer NOTIFY mediaChanged)
    Q_PROPERTY(QString trackTitle READ trackTitle NOTIFY mediaChanged)
    Q_PROPERTY(QString trackArtist READ trackArtist NOTIFY mediaChanged)
    Q_PROPERTY(QString trackArtUrl READ trackArtUrl NOTIFY mediaChanged)
    Q_PROPERTY(bool isPlaying READ isPlaying NOTIFY mediaChanged)

    // Desktop visibility & occlusion auto-pause
    Q_PROPERTY(bool desktopVisible READ desktopVisible NOTIFY animationsActiveChanged)
    Q_PROPERTY(bool animationsActive READ animationsActive NOTIFY animationsActiveChanged)

    // Confidant / Mission Deadline Countdown
    Q_PROPERTY(QString deadlineTitle READ deadlineTitle NOTIFY deadlineChanged)
    Q_PROPERTY(QString deadlineDate READ deadlineDate NOTIFY deadlineChanged)
    Q_PROPERTY(int daysUntilDeadline READ daysUntilDeadline NOTIFY deadlineChanged)

    // Meta-Nav Launcher & Window Switcher
    Q_PROPERTY(QVariantList apps READ apps NOTIFY appsChanged)
    Q_PROPERTY(QVariantList openWindows READ openWindows NOTIFY windowsChanged)

    Q_PROPERTY(QString themeDir READ themeDir CONSTANT)

public:
    explicit P5RBridge(QObject *parent = nullptr);
    ~P5RBridge() override;

    QString barEdge() const { return m_barEdge; }
    void setBarEdge(const QString &edge);

    bool sfxEnabled() const { return m_sfxEnabled; }
    void setSfxEnabled(bool v);

    bool stealthMode() const { return m_stealthMode; }
    void setStealthMode(bool v);

    int sceneIndex() const { return m_sceneIndex; }
    QString sceneName() const;

    int activeWorkspace() const { return m_activeWorkspace; }
    QString activePalaceName() const;
    QString activePalaceAccent() const;
    QVariantList occupiedWorkspaces() const { return m_occupiedWorkspaces; }
    QString activeWindowTitle() const { return m_activeWindowTitle; }
    QString activeWindowClass() const { return m_activeWindowClass; }

    int batteryPercent() const { return m_batPercent; }
    bool batteryCharging() const { return m_batCharging; }
    QString batteryString() const { return QString::number(m_batPercent) + QStringLiteral("%"); }

    int volumePercent() const { return m_volPercent; }
    bool volumeMuted() const { return m_volMuted; }
    int brightnessPercent() const { return m_brightPercent; }

    int cpuPercent() const { return m_cpuPercent; }
    int ramPercent() const { return m_ramPercent; }
    int cpuTemp() const { return m_cpuTemp; }
    QString memText() const { return m_memText; }
    QString netSsid() const { return m_netSsid; }
    bool netConnected() const { return m_netConnected; }

    bool wifiEnabled() const { return m_wifiEnabled; }
    QVariantList wifiNetworks() const { return m_wifiNetworks; }
    bool btEnabled() const { return m_btEnabled; }
    QVariantList btDevices() const { return m_btDevices; }
    QString powerProfile() const { return m_powerProfile; }
    int activeShader() const { return m_activeShader; }

    bool hasPlayer() const { return m_hasPlayer; }
    QString trackTitle() const { return m_trackTitle; }
    QString trackArtist() const { return m_trackArtist; }
    QString trackArtUrl() const { return m_trackArtUrl; }
    bool isPlaying() const { return m_isPlaying; }

    bool desktopVisible() const { return m_desktopVisible; }
    bool animationsActive() const { return !m_stealthMode && m_desktopVisible; }

    QString deadlineTitle() const { return m_deadlineTitle; }
    QString deadlineDate() const { return m_deadlineDate; }
    int daysUntilDeadline() const;

    QVariantList apps() const { return m_apps; }
    QVariantList openWindows() const { return m_openWindows; }
    QString themeDir() const { return m_themeDir; }

    // QML invokables
    Q_INVOKABLE QString palaceNameFor(int wsId) const;
    Q_INVOKABLE void cycleBarEdge();
    Q_INVOKABLE void cycleScene();
    Q_INVOKABLE void toggleStealth();
    Q_INVOKABLE void toggleSfx();
    Q_INVOKABLE void playSfx(const QString &name);

    Q_INVOKABLE void switchWorkspace(int id);
    Q_INVOKABLE void focusWindow(const QString &address);
    Q_INVOKABLE void refreshWindows();
    Q_INVOKABLE void refreshApps();
    Q_INVOKABLE void launchApp(const QString &execLine);

    Q_INVOKABLE void volumeUp();
    Q_INVOKABLE void volumeDown();
    Q_INVOKABLE void volumeToggleMute();
    Q_INVOKABLE void setVolume(int pct);

    Q_INVOKABLE void brightnessUp();
    Q_INVOKABLE void brightnessDown();
    Q_INVOKABLE void setBrightness(int pct);

    Q_INVOKABLE void refreshControlCenter();
    Q_INVOKABLE void toggleWifi();
    Q_INVOKABLE void connectWifi(const QString &ssid);
    Q_INVOKABLE void toggleBluetooth();
    Q_INVOKABLE void connectBluetooth(const QString &mac);
    Q_INVOKABLE void setPowerProfile(const QString &profile);
    Q_INVOKABLE void toggleShader(int index);

    Q_INVOKABLE void mediaToggle();
    Q_INVOKABLE void mediaNext();
    Q_INVOKABLE void mediaPrevious();

    Q_INVOKABLE void setDeadline(const QString &title, const QString &isoDate);

    Q_INVOKABLE void sessionLock();
    Q_INVOKABLE void sessionLogout();
    Q_INVOKABLE void sessionSuspend();
    Q_INVOKABLE void sessionReboot();
    Q_INVOKABLE void sessionShutdown();

    Q_INVOKABLE void runDetached(const QString &program, const QStringList &args);

signals:
    void barEdgeChanged();
    void sfxEnabledChanged();
    void stealthModeChanged();
    void sceneChanged();
    void hyprChanged();
    void batteryChanged();
    void volumeChanged();
    void brightnessChanged();
    void vitalsChanged();
    void controlChanged();
    void mediaChanged();
    void animationsActiveChanged();
    void deadlineChanged();
    void appsChanged();
    void windowsChanged();
    void ipcCommand(const QString &command);
    void cutInRequested(const QString &headline, const QString &subline);
    void osdRequested(const QString &kind, int value, bool muted);
    void toastRequested(const QString &senderName, const QString &summary, const QString &body);

private:
    void loadState();
    void saveState();
    void startIpcServer();
    void startNotifWatcher();
    void connectHyprEvents();
    void pollHyprState();
    void pollBattery();
    void pollVolume(bool emitOsd = false);
    void pollBrightness(bool emitOsd = false);
    void pollVitals();
    void pollMedia();
    void applySceneWallpaper();
    void applyStealthToMpvpaper();
    void syncHyprWorkspaceAnim();
    void applyPalaceBorderAccent(int wsId);

    QString m_themeDir;
    QString m_statePath;

    QString m_barEdge = QStringLiteral("top");
    bool m_sfxEnabled = true;
    bool m_stealthMode = false;
    int m_sceneIndex = 0;

    int m_activeWorkspace = 1;
    int m_lastBorderWs = -1;
    QVariantList m_occupiedWorkspaces;
    QString m_activeWindowTitle;
    QString m_activeWindowClass;
    bool m_desktopVisible = true;
    QString m_hyprSig;

    int m_batPercent = 100;
    bool m_batCharging = false;
    bool m_batKnown = false;

    int m_volPercent = 50;
    bool m_volMuted = false;
    int m_brightPercent = 80;

    int m_cpuPercent = 0;
    int m_ramPercent = 0;
    int m_cpuTemp = 0;
    QString m_memText = QStringLiteral("--");
    QString m_netSsid;
    bool m_netConnected = false;
    qint64 m_prevIdle = 0;
    qint64 m_prevTotal = 0;

    bool m_wifiEnabled = true;
    QVariantList m_wifiNetworks;
    bool m_btEnabled = false;
    QVariantList m_btDevices;
    QString m_powerProfile = QStringLiteral("balanced");
    int m_activeShader = -1;

    bool m_hasPlayer = false;
    QString m_playerService;
    QString m_trackTitle = QStringLiteral("No Media");
    QString m_trackArtist;
    QString m_trackArtUrl;
    bool m_isPlaying = false;

    QString m_deadlineTitle = QStringLiteral("STEAL THE TREASURE");
    QString m_deadlineDate;

    QVariantList m_apps;
    QVariantList m_openWindows;

    QTimer m_batTimer;
    QTimer m_volTimer;
    QTimer m_vitalsTimer;
    QTimer m_mediaTimer;
    QTimer m_hyprDebounce;

    QLocalServer *m_ipcServer = nullptr;
    QLocalSocket *m_hyprSock = nullptr;
    QProcess *m_notifProc = nullptr;
    QString m_notifBuf;
};
