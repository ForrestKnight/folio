#pragma once

#include <QMimeData>
#include <QObject>
#include <QPointF>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>

// A drag held still over a window says nothing more until it moves, so what
// comes under it meanwhile (the folder that sprang open in place of the one
// it was held over) never hears it arrive, and a drop there is lost. This
// remembers where the drag is held over `item`'s window, to say so again
// once what's under it has changed.
class HeldDrag : public QObject {
    Q_OBJECT
    Q_PROPERTY(QQuickItem *item READ item WRITE setItem NOTIFY itemChanged)

public:
    explicit HeldDrag(QObject *parent = nullptr) : QObject(parent) {}

    QQuickItem *item() const { return m_item; }
    void setItem(QQuickItem *item);
    // Tells the window the drag is where it was, for what's under it now.
    Q_INVOKABLE void again();

signals:
    void itemChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void watch(QQuickWindow *window);

    QPointer<QQuickItem> m_item;
    QPointer<QQuickWindow> m_window;
    // The drag over the window, as last heard of.
    QPointer<const QMimeData> m_data;
    QPointF m_position;
    Qt::DropActions m_actions;
    Qt::MouseButtons m_buttons;
    Qt::KeyboardModifiers m_modifiers;
    bool m_saying = false;
};
