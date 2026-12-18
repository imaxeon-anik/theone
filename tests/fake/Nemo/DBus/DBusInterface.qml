import QtQuick 2.6
// Stand-in for Nemo.DBus's DBusInterface: records calls instead of making them.
QtObject {
    property string service
    property string path
    property string iface
    property var calls: []
    function call(method, args) {
        calls = calls.concat([service + " " + path + " " + iface + "." + method + " " + JSON.stringify(args)])
    }
}
