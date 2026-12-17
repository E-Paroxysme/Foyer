import QtQuick
QtObject {
  enum Precision { Hours, Minutes, Seconds }
  property int precision: 1
  property date date: new Date()
  property int hours: date.getHours()
  property int minutes: date.getMinutes()
}
