{
  "$GMExtension": "",
  "%Name": "GMMQTT",
  "androidactivityinject": null,
  "androidclassname": "GMMQTT",
  "androidcodeinjection": "",
  "androidinject": null,
  "androidmanifestinject": null,
  "androidPermissions": [
    "android.permission.INTERNET"
  ],
  "androidProps": true,
  "androidsourcedir": "",
  "author": "",
  "classname": "GMMQTT",
  "copyToTargets": -1,
  "description": "GMMQTT: MQTT 3.1.1 / 5.0 client (TCP, TLS, WebSockets)",
  "exportToGame": true,
  "extensionVersion": "1.0.0",
  "files": [
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": 9223372036854775775,
      "filename": "GMMQTT.ext",
      "final": "mqtt_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__mqtt_version",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__mqtt_last_error",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_shutdown",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_payload_read",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_payload_read",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_payload_read",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_payload_free",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} payload\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_payload_free",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_payload_free",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_topic_matches",
          "argCount": 2,
          "args": [
            1,
            1
          ],
          "documentation": "@param {String} filter\n@param {String} topic\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_topic_matches",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_topic_matches",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_create",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_create",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_create",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_connect",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_connect",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_connect",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_disconnect",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} client\n@param {Real} reason_code\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_disconnect",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_disconnect",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_destroy",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_destroy",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_destroy",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_get_state",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_get_state",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_get_state",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_is_connected",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_is_connected",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_is_connected",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_get_pending",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_get_pending",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "mqtt_get_pending",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_publish",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_publish",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_publish",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_publish_buffer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_publish_buffer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_publish_buffer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_subscribe",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_subscribe",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_subscribe",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_subscribe_multiple",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_subscribe_multiple",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_subscribe_multiple",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_unsubscribe",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_unsubscribe",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_unsubscribe",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_unsubscribe_multiple",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_unsubscribe_multiple",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__mqtt_unsubscribe_multiple",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMMQTT_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMMQTT_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMMQTT_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMMQTT_queue_buffer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMMQTT_queue_buffer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMMQTT_queue_buffer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 4,
      "name": "",
      "origname": "",
      "ProxyFiles": [
        {
          "$GMProxyFile": "",
          "%Name": "GMMQTT.dll",
          "name": "GMMQTT.dll",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 6
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMMQTT.dylib",
          "name": "libGMMQTT.dylib",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 1
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMMQTT.so",
          "name": "libGMMQTT.so",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 7
        }
      ],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    },
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": 32,
      "filename": "GMMQTT.js",
      "final": "mqtt_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__mqtt_version",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__mqtt_last_error",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_shutdown",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_payload_read",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_payload_read",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_payload_read",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_payload_free",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} payload\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_payload_free",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_payload_free",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_topic_matches",
          "argCount": 2,
          "args": [
            1,
            1
          ],
          "documentation": "@param {String} filter\n@param {String} topic\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_topic_matches",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_topic_matches",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_create",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_create",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_create",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_connect",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_connect",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_connect",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_disconnect",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} client\n@param {Real} reason_code\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_disconnect",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_disconnect",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_destroy",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_destroy",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_destroy",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_get_state",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_get_state",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_get_state",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_is_connected",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_is_connected",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_is_connected",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "mqtt_get_pending",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} client\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_get_pending",
          "help": "",
          "hidden": false,
          "kind": 5,
          "name": "mqtt_get_pending",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_publish",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_publish",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_publish",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_publish_buffer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_publish_buffer",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_publish_buffer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_subscribe",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_subscribe",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_subscribe",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_subscribe_multiple",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_subscribe_multiple",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_subscribe_multiple",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_unsubscribe",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_unsubscribe",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_unsubscribe",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__mqtt_unsubscribe_multiple",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__mqtt_unsubscribe_multiple",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__mqtt_unsubscribe_multiple",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMMQTT_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMMQTT_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__GMMQTT_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMMQTT_queue_buffer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMMQTT_queue_buffer",
          "help": "",
          "hidden": true,
          "kind": 5,
          "name": "__GMMQTT_queue_buffer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 5,
      "name": "",
      "origname": "",
      "ProxyFiles": [],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    }
  ],
  "gradleinject": null,
  "hasConvertedCodeInjection": true,
  "helpfile": "",
  "HTML5CodeInjection": "",
  "html5Props": true,
  "IncludedResources": [],
  "installdir": "",
  "iosCocoaPodDependencies": "",
  "iosCocoaPods": "",
  "ioscodeinjection": "",
  "iosdelegatename": "",
  "iosplistinject": "",
  "iosProps": true,
  "iosSystemFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "Security.framework",
      "embed": 0,
      "name": "Security.framework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "iosThirdPartyFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "GMMQTT.xcframework",
      "embed": 0,
      "name": "GMMQTT.xcframework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "license": "MIT",
  "maccompilerflags": "",
  "maclinkerflags": "-ObjC",
  "macsourcedir": "",
  "name": "GMMQTT",
  "options": [],
  "optionsFile": "options.json",
  "packageId": "",
  "parent": {
    "name": "GMMQTT",
    "path": "folders/GMMQTT.yy"
  },
  "productId": "",
  "resourceType": "GMExtension",
  "resourceVersion": "2.0",
  "sourcedir": "",
  "supportedTargets": -1,
  "tvosclassname": null,
  "tvosCocoaPodDependencies": "",
  "tvosCocoaPods": "",
  "tvoscodeinjection": "",
  "tvosdelegatename": null,
  "tvosmaccompilerflags": "",
  "tvosmaclinkerflags": "",
  "tvosplistinject": null,
  "tvosProps": false,
  "tvosSystemFrameworkEntries": [],
  "tvosThirdPartyFrameworkEntries": []
}
