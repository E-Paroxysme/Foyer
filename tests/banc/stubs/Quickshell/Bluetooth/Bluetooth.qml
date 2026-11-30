pragma Singleton
import QtQuick
QtObject { property var defaultAdapter: ({ enabled: false, discovering: false }); property var devices: ({ values: [] }) }