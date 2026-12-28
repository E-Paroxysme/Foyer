pragma Singleton
import QtQuick
QtObject { property bool onBattery: true
  property var displayDevice: ({ percentage: 0.82, state: 2, isLaptopBattery: true, ready: true, timeToEmpty: 9000, timeToFull: 0, isPresent: true, iconName: "battery" })
  property var devices: ({ values: [{ type: 2, isLaptopBattery: true, percentage: 0.82, state: 2 }, { type: 5, isLaptopBattery: false, percentage: 0.12, state: 2, model: "MX" }] }) }