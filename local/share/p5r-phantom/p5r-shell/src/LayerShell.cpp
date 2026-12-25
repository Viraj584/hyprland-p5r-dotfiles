#include "LayerShell.h"

#include <QColor>
#include <QDebug>
#include <QPlatformSurfaceEvent>
#include <QRegion>
#include <QScreen>
#include <qpa/qwindowsysteminterface.h>
#include <QtWaylandClient/private/qwaylanddisplay_p.h>
#include <QtWaylandClient/private/qwaylandscreen_p.h>
#include <QtWaylandClient/private/qwaylandwindow_p.h>

#include <wayland-client.h>

class P5RLayerShellSurface : public QtWaylandClient::QWaylandShellSurface {
public:
    P5RLayerShellSurface(QtWaylandClient::QWaylandWindow *window,
                         zwlr_layer_shell_v1 *shell,
                         LayerWindow *layerWin)
        : QtWaylandClient::QWaylandShellSurface(window)
        , m_layerWin(layerWin)
    {
        wl_output *out = nullptr;
        if (auto *ws = QtWaylandClient::QWaylandScreen::waylandScreenFromWindow(window->window())) {
            out = ws->output();
        }
        uint32_t layer = layerWin ? static_cast<uint32_t>(layerWin->layer()) : ZWLR_LAYER_SHELL_V1_LAYER_TOP;
        QByteArray ns = layerWin ? layerWin->namespaceName().toUtf8() : QByteArray("p5r-phantom.layer");

        m_layerSurface = zwlr_layer_shell_v1_get_layer_surface(
            shell, wlSurface(), out, layer, ns.constData());

        static const zwlr_layer_surface_v1_listener listener = {
            &P5RLayerShellSurface::handleConfigure,
            &P5RLayerShellSurface::handleClosed
        };
        zwlr_layer_surface_v1_add_listener(m_layerSurface, &listener, this);

        if (m_layerWin) {
            m_layerWin->attachShellSurface(this);
        }
        qInfo() << "[p5r-phantom-shell] Created layer surface:" << ns << "layer=" << layer;
        applyProperties(false);
    }

    ~P5RLayerShellSurface() override {
        if (m_layerWin) {
            m_layerWin->detachShellSurface(this);
        }
        if (m_layerSurface) {
            zwlr_layer_surface_v1_destroy(m_layerSurface);
            m_layerSurface = nullptr;
        }
    }

    bool isExposed() const override {
        return m_configured;
    }

    void applyConfigure() override {
        if (m_hasPendingConfigure) {
            m_hasPendingConfigure = false;
            zwlr_layer_surface_v1_ack_configure(m_layerSurface, m_pendingSerial);
        }
        const bool wasConfigured = m_configured;
        m_configured = true;
        if (m_pendingSize.isValid() && !m_pendingSize.isEmpty()) {
            m_lastConfiguredSize = m_pendingSize;
            resizeFromApplyConfigure(m_pendingSize);
        }
        if (!wasConfigured) {
            window()->updateExposure();
        }
    }

    void setWindowSize(const QSize &size) override {
        Q_UNUSED(size);
    }

    void applyProperties(bool commit) {
        if (!m_layerSurface || !m_layerWin) return;

        uint32_t anchors = 0;
        if (m_layerWin->anchorTop()) anchors |= ZWLR_LAYER_SURFACE_V1_ANCHOR_TOP;
        if (m_layerWin->anchorBottom()) anchors |= ZWLR_LAYER_SURFACE_V1_ANCHOR_BOTTOM;
        if (m_layerWin->anchorLeft()) anchors |= ZWLR_LAYER_SURFACE_V1_ANCHOR_LEFT;
        if (m_layerWin->anchorRight()) anchors |= ZWLR_LAYER_SURFACE_V1_ANCHOR_RIGHT;

        bool stretchX = m_layerWin->anchorLeft() && m_layerWin->anchorRight();
        bool stretchY = m_layerWin->anchorTop() && m_layerWin->anchorBottom();
        uint32_t reqW = stretchX ? 0 : static_cast<uint32_t>(qMax(1, m_layerWin->implicitWidth() > 0 ? m_layerWin->implicitWidth() : m_layerWin->width()));
        uint32_t reqH = stretchY ? 0 : static_cast<uint32_t>(qMax(1, m_layerWin->implicitHeight() > 0 ? m_layerWin->implicitHeight() : m_layerWin->height()));

        int mt = m_layerWin->marginTop();
        int mr = m_layerWin->marginRight();
        int mb = m_layerWin->marginBottom();
        int ml = m_layerWin->marginLeft();
        int ez = m_layerWin->exclusiveZone();
        uint32_t kb = static_cast<uint32_t>(m_layerWin->keyboardInteractivity());
        bool pt = m_layerWin->inputPassThrough();

        if (m_appliedOnce &&
            anchors == m_lastAnchors && reqW == m_lastW && reqH == m_lastH &&
            mt == m_lastMT && mr == m_lastMR && mb == m_lastMB && ml == m_lastML &&
            ez == m_lastEZ && kb == m_lastKB && pt == m_lastPT) {
            return;
        }
        m_appliedOnce = true;
        m_lastAnchors = anchors; m_lastW = reqW; m_lastH = reqH;
        m_lastMT = mt; m_lastMR = mr; m_lastMB = mb; m_lastML = ml;
        m_lastEZ = ez; m_lastKB = kb; m_lastPT = pt;

        zwlr_layer_surface_v1_set_anchor(m_layerSurface, anchors);
        zwlr_layer_surface_v1_set_margin(m_layerSurface, mt, mr, mb, ml);
        zwlr_layer_surface_v1_set_exclusive_zone(m_layerSurface, ez);
        zwlr_layer_surface_v1_set_keyboard_interactivity(m_layerSurface, kb);
        zwlr_layer_surface_v1_set_size(m_layerSurface, reqW, reqH);

        if (pt) {
            m_layerWin->setMask(QRegion(0, 0, 0, 0));
        } else {
            m_layerWin->setMask(QRegion());
        }

        if (commit && wlSurface()) {
            wl_surface_commit(wlSurface());
        }
    }

private:
    static void handleConfigure(void *data, zwlr_layer_surface_v1 *surf,
                                uint32_t serial, uint32_t width, uint32_t height) {
        auto *self = static_cast<P5RLayerShellSurface *>(data);

        int w = static_cast<int>(width);
        int h = static_cast<int>(height);
        if (w <= 0 && self->m_layerWin) {
            w = self->m_layerWin->implicitWidth() > 0 ? self->m_layerWin->implicitWidth() : self->m_layerWin->width();
        }
        if (h <= 0 && self->m_layerWin) {
            h = self->m_layerWin->implicitHeight() > 0 ? self->m_layerWin->implicitHeight() : self->m_layerWin->height();
        }
        const QSize sz(qMax(1, w), qMax(1, h));

        if (self->m_configured && sz == self->m_lastConfiguredSize) {
            zwlr_layer_surface_v1_ack_configure(surf, serial);
            return;
        }

        self->m_pendingSerial = serial;
        self->m_hasPendingConfigure = true;
        self->m_pendingSize = sz;
        self->applyConfigureWhenPossible();
    }

    static void handleClosed(void *data, zwlr_layer_surface_v1 *) {
        auto *self = static_cast<P5RLayerShellSurface *>(data);
        if (self->m_layerWin) {
            self->m_layerWin->hide();
        }
    }

    zwlr_layer_surface_v1 *m_layerSurface = nullptr;
    LayerWindow *m_layerWin = nullptr;
    QSize m_pendingSize;
    QSize m_lastConfiguredSize;
    uint32_t m_pendingSerial = 0;
    bool m_hasPendingConfigure = false;
    bool m_configured = false;
    bool m_appliedOnce = false;
    uint32_t m_lastAnchors = 0, m_lastW = 0, m_lastH = 0, m_lastKB = 0;
    int m_lastMT = 0, m_lastMR = 0, m_lastMB = 0, m_lastML = 0, m_lastEZ = 0;
    bool m_lastPT = false;
};

// ---------------- P5RLayerShellIntegration ----------------

P5RLayerShellIntegration *P5RLayerShellIntegration::instance() {
    static P5RLayerShellIntegration inst;
    return &inst;
}

void P5RLayerShellIntegration::registryGlobal(void *data, struct wl_registry *registry,
                                              uint32_t id, const QString &interface,
                                              uint32_t version) {
    auto *self = static_cast<P5RLayerShellIntegration *>(data);
    if (interface == QLatin1String(zwlr_layer_shell_v1_interface.name) && !self->m_layerShell) {
        self->m_version = qMin<uint32_t>(version, 4);
        self->m_layerShell = static_cast<zwlr_layer_shell_v1 *>(
            wl_registry_bind(registry, id, &zwlr_layer_shell_v1_interface, self->m_version));
    }
}

bool P5RLayerShellIntegration::initialize(QtWaylandClient::QWaylandDisplay *display) {
    if (m_initialized) return m_layerShell != nullptr;
    m_initialized = true;
    display->addRegistryListener(&P5RLayerShellIntegration::registryGlobal, this);
    if (!m_layerShell) {
        for (const auto &g : display->globals()) {
            if (g.interface == QLatin1String(zwlr_layer_shell_v1_interface.name)) {
                m_version = qMin<uint32_t>(g.version, 4);
                m_layerShell = static_cast<zwlr_layer_shell_v1 *>(
                    wl_registry_bind(g.registry, g.id, &zwlr_layer_shell_v1_interface, m_version));
                break;
            }
        }
    }
    return m_layerShell != nullptr;
}

QtWaylandClient::QWaylandShellSurface *
P5RLayerShellIntegration::createShellSurface(QtWaylandClient::QWaylandWindow *window) {
    if (!m_layerShell) {
        initialize(window->display());
    }
    if (!m_layerShell) {
        qWarning() << "zwlr_layer_shell_v1 unavailable on compositor";
        return nullptr;
    }
    auto *lw = qobject_cast<LayerWindow *>(window->window());
    return new P5RLayerShellSurface(window, m_layerShell, lw);
}

// ---------------- LayerWindow ----------------

LayerWindow::LayerWindow(QWindow *parent)
    : QQuickWindow(parent)
{
    setColor(Qt::transparent);
    setFlags(Qt::FramelessWindowHint);
}

LayerWindow::~LayerWindow() = default;

void LayerWindow::setLayer(int v) {
    if (m_layer == v) return;
    m_layer = v;
    emit layerChanged();
}

void LayerWindow::setAnchorTop(bool v) { if (m_anchorTop != v) { m_anchorTop = v; emit anchorsChanged(); syncSurface(); } }
void LayerWindow::setAnchorBottom(bool v) { if (m_anchorBottom != v) { m_anchorBottom = v; emit anchorsChanged(); syncSurface(); } }
void LayerWindow::setAnchorLeft(bool v) { if (m_anchorLeft != v) { m_anchorLeft = v; emit anchorsChanged(); syncSurface(); } }
void LayerWindow::setAnchorRight(bool v) { if (m_anchorRight != v) { m_anchorRight = v; emit anchorsChanged(); syncSurface(); } }

void LayerWindow::setMarginTop(int v) { if (m_marginTop != v) { m_marginTop = v; emit marginsChanged(); syncSurface(); } }
void LayerWindow::setMarginBottom(int v) { if (m_marginBottom != v) { m_marginBottom = v; emit marginsChanged(); syncSurface(); } }
void LayerWindow::setMarginLeft(int v) { if (m_marginLeft != v) { m_marginLeft = v; emit marginsChanged(); syncSurface(); } }
void LayerWindow::setMarginRight(int v) { if (m_marginRight != v) { m_marginRight = v; emit marginsChanged(); syncSurface(); } }

void LayerWindow::setExclusiveZone(int v) {
    if (m_exclusiveZone != v) { m_exclusiveZone = v; emit exclusiveZoneChanged(); syncSurface(); }
}

void LayerWindow::setKeyboardInteractivity(int v) {
    if (m_keyboardInteractivity != v) { m_keyboardInteractivity = v; emit keyboardInteractivityChanged(); syncSurface(); }
}

void LayerWindow::setNamespaceName(const QString &v) {
    if (m_namespaceName != v) { m_namespaceName = v; emit namespaceNameChanged(); }
}

void LayerWindow::setImplicitWidth(int v) {
    if (m_implicitWidth != v) {
        m_implicitWidth = v;
        if (v > 0 && !(m_anchorLeft && m_anchorRight)) setWidth(v);
        emit implicitSizeChanged();
        syncSurface();
    }
}

void LayerWindow::setImplicitHeight(int v) {
    if (m_implicitHeight != v) {
        m_implicitHeight = v;
        if (v > 0 && !(m_anchorTop && m_anchorBottom)) setHeight(v);
        emit implicitSizeChanged();
        syncSurface();
    }
}

void LayerWindow::setInputPassThrough(bool v) {
    if (m_inputPassThrough != v) {
        m_inputPassThrough = v;
        emit inputPassThroughChanged();
        syncSurface();
    }
}

void LayerWindow::applyEdgeLayout(bool top, bool bottom, bool left, bool right,
                                  int widthPx, int heightPx, int ez,
                                  int mt, int mr, int mb, int ml) {
    m_anchorTop = top;
    m_anchorBottom = bottom;
    m_anchorLeft = left;
    m_anchorRight = right;
    m_implicitWidth = widthPx;
    m_implicitHeight = heightPx;
    m_exclusiveZone = ez;
    m_marginTop = mt;
    m_marginRight = mr;
    m_marginBottom = mb;
    m_marginLeft = ml;

    emit anchorsChanged();
    emit marginsChanged();
    emit exclusiveZoneChanged();
    emit implicitSizeChanged();
    syncSurface();
}

void LayerWindow::attachShellSurface(P5RLayerShellSurface *surf) {
    m_surface = surf;
}

void LayerWindow::detachShellSurface(P5RLayerShellSurface *surf) {
    if (m_surface == surf) m_surface = nullptr;
}

void LayerWindow::setLayerVisible(bool v) {
    if (m_wantVisible == v && isVisible() == v) return;
    m_wantVisible = v;
    emit layerVisibleChanged();
    if (!m_complete) return;
    if (v) {
        if (!handle()) create();
        ensureShellIntegration();
        QQuickWindow::setVisible(true);
    } else {
        QQuickWindow::setVisible(false);
    }
}

void LayerWindow::classBegin() {
    m_complete = false;
}

void LayerWindow::componentComplete() {
    m_complete = true;
    if (m_wantVisible) {
        if (!handle()) create();
        ensureShellIntegration();
        QQuickWindow::setVisible(true);
    }
}

void LayerWindow::syncSurface() {
    if (m_surface) {
        m_surface->applyProperties(true);
    }
}

void LayerWindow::ensureShellIntegration() {
    if (auto *pw = handle()) {
        auto *wlWin = static_cast<QtWaylandClient::QWaylandWindow *>(pw);
        if (wlWin) {
            auto *integ = P5RLayerShellIntegration::instance();
            if (!integ->initialize(wlWin->display())) {
                qWarning() << "[p5r-phantom-shell] Failed to initialize zwlr_layer_shell_v1";
                return;
            }
            if (wlWin->shellIntegration() != integ) {
                wlWin->setShellIntegration(integ);
            }
        }
    }
}

bool LayerWindow::event(QEvent *ev) {
    if (ev->type() == QEvent::PlatformSurface) {
        auto *pse = static_cast<QPlatformSurfaceEvent *>(ev);
        if (pse->surfaceEventType() == QPlatformSurfaceEvent::SurfaceCreated) {
            ensureShellIntegration();
        }
    }
    return QQuickWindow::event(ev);
}
