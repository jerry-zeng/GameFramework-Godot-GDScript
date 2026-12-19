class_name WebRequestComponent
extends GameFrameworkComponent
## Web 请求组件。

const DEFAULT_TIMEOUT := 30.0

## 每个请求的等待器，按序列编号登记，避免多个请求同时完成时丢失唤醒。
class RequestAwaiter:
    extends RefCounted

    signal completed(args: WebRequestCompleteEventArgs)

@export var web_request_agent_helper: Script = DefaultWebRequestAgentHelper
@export var web_request_agent_helper_count := 4

var _web_request_manager: WebRequestManager
var _event_component: EventComponent
var _instance_root: Node
var _awaiters: Dictionary = {}


func on_init() -> void:
    super.on_init()
    _web_request_manager = GameFrameworkEntry.get_module(WebRequestManager) as WebRequestManager
    if _web_request_manager == null:
        GFLog.fatal("Web request manager is invalid.")

    _event_component = GameEntry.get_component(EventComponent) as EventComponent
    _web_request_manager.web_request_success.connect(_on_web_request_success)
    _web_request_manager.web_request_failure.connect(_on_web_request_failure)

    _instance_root = get_node_or_null("WebRequestInstanceRoot")
    if _instance_root == null:
        _instance_root = Node.new()
        _instance_root.name = "WebRequestInstanceRoot"
        add_child(_instance_root)

    for i in web_request_agent_helper_count:
        var helper := web_request_agent_helper.new() as WebRequestAgentHelperBase
        if helper == null:
            GFLog.error("[WebRequestComponent] Can not create web request agent helper '%s'." % web_request_agent_helper)
            continue

        helper.name = "%s%d" % [GFScript.get_class_name(web_request_agent_helper), i]
        _instance_root.add_child(helper)
        _web_request_manager.add_web_request_agent_helper(helper)


func on_exit_tree() -> void:
    if _web_request_manager != null:
        _web_request_manager.web_request_success.disconnect(_on_web_request_success)
        _web_request_manager.web_request_failure.disconnect(_on_web_request_failure)

    # 关闭时补全所有挂起的请求，避免 await 调用方永久挂起。
    for awaiter: RequestAwaiter in _awaiters.values():
        awaiter.completed.emit(null)
    _awaiters.clear()

    super.on_exit_tree()


## 发起请求，结果通过全局事件 WebRequestCompleteEventArgs 推送。
func send_request(url: String, timeout: float = DEFAULT_TIMEOUT) -> void:
    if not _validate_url(url):
        return

    _web_request_manager.add_web_request(url, "", timeout)


## 发起请求并等待完成，结果同时会通过全局事件推送。
func send_request_async(url: String, post_data: String = "", timeout: float = DEFAULT_TIMEOUT) -> WebRequestCompleteEventArgs:
    if not _validate_url(url):
        return null

    var awaiter := RequestAwaiter.new()
    var serial_id := _web_request_manager.add_web_request(url, post_data, timeout)
    if serial_id <= 0:
        return null

    _awaiters[serial_id] = awaiter

    var args: WebRequestCompleteEventArgs = await awaiter.completed
    return args


func _on_web_request_success(e: WebRequestSuccessEventArgs) -> void:
    _complete(e.serial_id, WebRequestCompleteEventArgs.new(e.web_request_uri, e.result, e.response_code, e.headers, e.body))
    GFLog.info("[WebRequestComponent] Request completed: %s, response code: %d" % [e.web_request_uri, e.response_code])


func _on_web_request_failure(e: WebRequestFailureEventArgs) -> void:
    _complete(e.serial_id, WebRequestCompleteEventArgs.new(e.web_request_uri, e.result, 0))
    GFLog.warning("[WebRequestComponent] Request failure: %s, error message: %s" % [e.web_request_uri, e.error_message])


func _complete(serial_id: int, args: WebRequestCompleteEventArgs) -> void:
    if _event_component != null:
        _event_component.fire(self, args)

    var awaiter := _awaiters.get(serial_id) as RequestAwaiter
    if awaiter != null:
        _awaiters.erase(serial_id)
        awaiter.completed.emit(args)


func _validate_url(url: String) -> bool:
    if url.is_empty():
        GFLog.error("[WebRequestComponent] SendRequest: url is null or empty.")
        return false

    return true
