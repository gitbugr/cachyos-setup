pragma Singleton
import QtQuick
import Quickshell

Singleton {
  function fileUrl(path) { return String(path).startsWith("file://") ? path : "file://" + path }
}
