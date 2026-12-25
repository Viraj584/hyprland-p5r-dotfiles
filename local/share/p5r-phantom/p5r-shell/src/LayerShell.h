#pragma once

#include <QQmlParserStatus>
#include <QQuickWindow>
#include <QString>
#include <QSize>
#include <QtWaylandClient/private/qwaylandshellintegration_p.h>
#include <QtWaylandClient/private/qwaylandshellsurface_p.h>

extern "C" {
#define namespace wl_namespace
#include "../wlr-layer-shell-unstable-v1-client-protocol.h"
#undef namespace
}

class P5RLayerShellSurface;

class LayerWindow : public QQuickWindow, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(bool visible READ isLayerVisible WRITE setLayerVisible NOTIFY layerVisibleChanged)
    Q_PROPERTY(int layer READ layer WRITE setLayer NOTIFY layerChanged)
    Q_PROPERTY(bool anchorTop READ anchorTop WRITE setAnchorTop NOTIFY anchorsChanged)
    Q_PROPERTY(bool anchorBottom READ anchorBottom WRITE setAnchorBottom NOTIFY anchorsChanged)
    Q_PROPERTY(bool anchorLeft READ anchorLeft WRITE setAnchorLeft NOTIFY anchorsChanged)
    Q_PROPERTY(bool anchorRight READ anchorRight WRITE setAnchorRight NOTIFY anchorsChanged)
    Q_PROPERTY(int marginTop READ marginTop WRITE setMarginTop NOTIFY marginsChanged)
    Q_PROPERTY(int marginBottom READ marginBottom WRITE setMarginBottom NOTIFY marginsChanged)
    Q_PROPERTY(int marginLeft READ marginLeft WRITE setMarginLeft NOTIFY marginsChanged)
    Q_PROPERTY(int marginRight READ marginRight WRITE setMarginRight NOTIFY marginsChanged)
    Q_PROPERTY(int exclusiveZone READ exclusiveZone WRITE setExclusiveZone NOTIFY exclusiveZoneChanged)
    Q_PROPERTY(int keyboardInteractivity READ keyboardInteractivity WRITE setKeyboardInteractivity NOTIFY keyboardInteractivityChanged)
    Q_PROPERTY(QString namespaceName READ namespaceName WRITE setNamespaceName NOTIFY namespaceNameChanged)
    Q_PROPERTY(int implicitWidth READ implicitWidth WRITE setImplicitWidth NOTIFY implicitSizeChanged)
    Q_PROPERTY(int implicitHeight READ implicitHeight WRITE setImplicitHeight NOTIFY implicitSizeChanged)
    Q_PROPERTY(bool inputPassThrough READ inputPassThrough WRITE setInputPassThrough NOTIFY inputPassThroughChanged)

public:
    explicit LayerWindow(QWindow *parent = nullptr);
    ~LayerWindow() override;

    bool isLayerVisible() const { return m_wantVisible; }
    void setLayerVisible(bool v);

    int layer() const { return m_layer; }
    void setLayer(int v);

    bool anchorTop() const { return m_anchorTop; }
    void setAnchorTop(bool v);
    bool anchorBottom() const { return m_anchorBottom; }
    void setAnchorBottom(bool v);
    bool anchorLeft() const { return m_anchorLeft; }
    void setAnchorLeft(bool v);
    bool anchorRight() const { return m_anchorRight; }
    void setAnchorRight(bool v);

    int marginTop() const { return m_marginTop; }
    void setMarginTop(int v);
    int marginBottom() const { return m_marginBottom; }
    void setMarginBottom(int v);
    int marginLeft() const { return m_marginLeft; }
    void setMarginLeft(int v);
    int marginRight() const { return m_marginRight; }
    void setMarginRight(int v);

    int exclusiveZone() const { return m_exclusiveZone; }
    void setExclusiveZone(int v);

    int keyboardInteractivity() const { return m_keyboardInteractivity; }
    void setKeyboardInteractivity(int v);

    QString namespaceName() const { return m_namespaceName; }
    void setNamespaceName(const QString &v);

    int implicitWidth() const { return m_implicitWidth; }
    void setImplicitWidth(int v);
    int implicitHeight() const { return m_implicitHeight; }
    void setImplicitHeight(int v);

    bool inputPassThrough() const { return m_inputPassThrough; }
    void setInputPassThrough(bool v);

    // Atomic geometry + anchor + exclusive-zone update for flicker-free Top <-> Left <-> Right bar flipping
    Q_INVOKABLE void applyEdgeLayout(bool top, bool bottom, bool left, bool right,
                                     int widthPx, int heightPx, int ez,
                                     int mt = 0, int mr = 0, int mb = 0, int ml = 0);

    void attachShellSurface(P5RLayerShellSurface *surf);
    void detachShellSurface(P5RLayerShellSurface *surf);

    void classBegin() override;
    void componentComplete() override;

signals:
    void layerVisibleChanged();
    void layerChanged();
    void anchorsChanged();
    void marginsChanged();
    void exclusiveZoneChanged();
    void keyboardInteractivityChanged();
    void namespaceNameChanged();
    void implicitSizeChanged();
    void inputPassThroughChanged();

protected:
    bool event(QEvent *ev) override;

private:
    void syncSurface();
    void ensureShellIntegration();

    int m_layer = 2; // ZWLR_LAYER_SHELL_V1_LAYER_TOP
    bool m_anchorTop = false;
    bool m_anchorBottom = false;
    bool m_anchorLeft = false;
    bool m_anchorRight = false;
    int m_marginTop = 0;
    int m_marginBottom = 0;
    int m_marginLeft = 0;
    int m_marginRight = 0;
    int m_exclusiveZone = 0;
    int m_keyboardInteractivity = 0;
    QString m_namespaceName = QStringLiteral("p5r-phantom.layer");
    int m_implicitWidth = 0;
    int m_implicitHeight = 0;
    bool m_inputPassThrough = false;
    bool m_complete = false;
    bool m_wantVisible = false;
    P5RLayerShellSurface *m_surface = nullptr;
};

class P5RLayerShellIntegration : public QtWaylandClient::QWaylandShellIntegration {
public:
    static P5RLayerShellIntegration *instance();

    bool initialize(QtWaylandClient::QWaylandDisplay *display) override;
    QtWaylandClient::QWaylandShellSurface *createShellSurface(QtWaylandClient::QWaylandWindow *window) override;

    zwlr_layer_shell_v1 *layerShell() const { return m_layerShell; }

private:
    P5RLayerShellIntegration() = default;
    static void registryGlobal(void *data, struct wl_registry *registry, uint32_t id,
                               const QString &interface, uint32_t version);

    bool m_initialized = false;
    zwlr_layer_shell_v1 *m_layerShell = nullptr;
    uint32_t m_version = 0;
};
