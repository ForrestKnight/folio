#include "helddrag.h"

#include <QCoreApplication>
#include <QDragMoveEvent>

void HeldDrag::setItem(QQuickItem *item) {
    if (item == m_item)
        return;
    if (m_item)
        disconnect(m_item, &QQuickItem::windowChanged, this, &HeldDrag::watch);
    m_item = item;
    if (m_item)
        connect(m_item, &QQuickItem::windowChanged, this, &HeldDrag::watch);
    watch(m_item ? m_item->window() : nullptr);
    emit itemChanged();
}

void HeldDrag::watch(QQuickWindow *window) {
    if (window == m_window)
        return;
    if (m_window)
        m_window->removeEventFilter(this);
    m_window = window;
    m_data.clear();
    if (m_window)
        m_window->installEventFilter(this);
}

bool HeldDrag::eventFilter(QObject *, QEvent *event) {
    switch (event->type()) {
    case QEvent::DragEnter:
    case QEvent::DragMove: {
        const auto *drag = static_cast<QDragMoveEvent *>(event);
        m_data = drag->mimeData();
        m_position = drag->position();
        m_actions = drag->possibleActions();
        m_buttons = drag->buttons();
        m_modifiers = drag->modifiers();
        break;
    }
    case QEvent::DragLeave:
    case QEvent::Drop:
        m_data.clear();
        break;
    default:
        break;
    }
    return false;
}

void HeldDrag::again() {
    if (!m_window || !m_data || m_saying)
        return;
    m_saying = true;
    QDragMoveEvent move(m_position.toPoint(), m_actions, m_data, m_buttons, m_modifiers);
    QCoreApplication::sendEvent(m_window, &move);
    m_saying = false;
}
