class_name ProcedureSliceTest
extends ProcedureBase
## 垂直切片验证流程，逐项验证转换后的架构决策是否成立。

const EVENT_ID_PING := 90001

var _failures: PackedStringArray = []
var _phase := 0
var _elapsed := 0.0
var _received := 0
var _language_changed := 0
var _language_changed_value := -1
var _scene_success := 0
var _scene_failure := 0
var _scene_unload := 0
var _entity_success := 0
var _entity_failure := 0
var _entity_hide := 0
var _ui_success := 0
var _ui_failure := 0
var _ui_close := 0
var _sound_success := 0
var _sound_failure := 0
var _last_sound_agent: Variant = null


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)
	GFLog.info("[SliceTest] 开始验证")

	_check_module_registry()
	_check_event_subscribe_and_fire_now()
	_check_unsubscribe_during_dispatch()
	_check_fsm_data()
	_check_setting()
	_check_data_node()
	_check_task_pool()
	_check_object_pool()
	_check_web_request()
	_check_download_counter()
	_check_download()
	_check_pack_version_list()
	_check_config()
	_check_utility()
	_check_archive_cipher()
	_check_archive_system()
	_check_localization()
	_check_resource_sync()

	# 延迟事件在下一帧分发，这里先抛出，等 on_update 收尾。
	GF.event().subscribe(EVENT_ID_PING, _on_ping)
	GF.event().fire(self, _make_ping())


func on_update(_fsm: Fsm, elapse_seconds: float, _real_elapse_seconds: float) -> void:
	_elapsed += elapse_seconds
	if _phase != 0 or _elapsed < 0.2:
		return

	_phase = 1
	_check_deferred_event()
	await _check_resource_async()
	await _check_scene()
	await _check_entity()
	await _check_ui()
	await _check_sound()
	await _check_debugger()
	_report()


func _make_ping() -> GameEventArgs:
	var e := PingEventArgs.new()
	e.payload = "ping"
	return e


func _on_ping(_sender: Variant, e: GameEventArgs) -> void:
	_received += 1
	if (e as PingEventArgs).payload != "ping":
		_failures.append("事件参数内容不符")


func _on_language_changed(_sender: Variant, e: GameEventArgs) -> void:
	_language_changed += 1
	_language_changed_value = (e as OnLanagueChangeEventArgs).language


func _on_scene_success(_sender: Variant, _e: GameEventArgs) -> void:
	_scene_success += 1


func _on_scene_failure(_sender: Variant, _e: GameEventArgs) -> void:
	_scene_failure += 1


func _on_scene_unload(_sender: Variant, _e: GameEventArgs) -> void:
	_scene_unload += 1


func _on_entity_success(_sender: Variant, _e: GameEventArgs) -> void:
	_entity_success += 1


func _on_entity_failure(_sender: Variant, _e: GameEventArgs) -> void:
	_entity_failure += 1


func _on_entity_hide(_sender: Variant, _e: GameEventArgs) -> void:
	_entity_hide += 1


func _on_ui_success(_sender: Variant, _e: GameEventArgs) -> void:
	_ui_success += 1


func _on_ui_failure(_sender: Variant, _e: GameEventArgs) -> void:
	_ui_failure += 1


func _on_ui_close(_sender: Variant, _e: GameEventArgs) -> void:
	_ui_close += 1


func _on_sound_success(_sender: Variant, e: GameEventArgs) -> void:
	_sound_success += 1
	_last_sound_agent = (e as PlaySoundSuccessEventArgs).sound_agent


func _on_sound_failure(_sender: Variant, _e: GameEventArgs) -> void:
	_sound_failure += 1


func _check_module_registry() -> void:
	var a := GameFrameworkEntry.get_module(EventManager)
	var b := GameFrameworkEntry.get_module(EventManager)
	if a == null or a != b:
		_failures.append("模块注册表未返回同一实例")


func _check_event_subscribe_and_fire_now() -> void:
	var pool := EventPool.new(EventPool.Mode.ALLOW_NO_HANDLER | EventPool.Mode.ALLOW_MULTI_HANDLER)
	var calls: Array = []
	var handler := func(_s: Variant, _e: GameEventArgs) -> void: calls.append(1)

	pool.subscribe(EVENT_ID_PING, handler)
	pool.fire_now(self, _make_ping())
	if calls.size() != 1:
		_failures.append("fire_now 未立即分发")

	pool.unsubscribe(EVENT_ID_PING, handler)
	pool.fire_now(self, _make_ping())
	if calls.size() != 1:
		_failures.append("退订后处理函数仍被调用")


func _check_unsubscribe_during_dispatch() -> void:
	var pool := EventPool.new(EventPool.Mode.ALLOW_NO_HANDLER | EventPool.Mode.ALLOW_MULTI_HANDLER)
	var second_called: Array = []
	var second := func(_s: Variant, _e: GameEventArgs) -> void: second_called.append(1)
	var first := func(_s: Variant, _e: GameEventArgs) -> void: pool.unsubscribe(EVENT_ID_PING, second)

	pool.subscribe(EVENT_ID_PING, first)
	pool.subscribe(EVENT_ID_PING, second)
	pool.fire_now(self, _make_ping())

	if not second_called.is_empty():
		_failures.append("分发期间退订的处理函数仍被调用")

	# 处理函数捕获了 pool，pool 又持有处理函数，必须显式断开否则循环引用泄漏。
	pool.shutdown()


func _check_fsm_data() -> void:
	var fsm := GF.fsm().create_fsm("SliceTestData", self, [SliceTestState.new()])
	if fsm == null:
		_failures.append("创建状态机失败")
		return

	fsm.set_data("key", 42)
	if fsm.get_data("key") != 42:
		_failures.append("状态机黑板读写不符")

	GF.fsm().destroy_fsm_instance(fsm)


func _check_deferred_event() -> void:
	if _received != 1:
		_failures.append("延迟事件分发次数不符：期望 1，实际 %d" % _received)
	if _language_changed != 2 or _language_changed_value != Language.Value.ENGLISH:
		_failures.append("语言切换事件不符：%d" % _language_changed)


func _check_setting() -> void:
	var setting := GF.setting()

	setting.set_bool("SliceTest.bool", true)
	setting.set_int("SliceTest.int", 7)
	setting.set_float("SliceTest.float", 1.5)
	setting.set_string("SliceTest.string", "text")
	setting.set_object("SliceTest.object", {"key": [1, 2, 3]})

	if not setting.get_bool("SliceTest.bool", false):
		_failures.append("设置项 bool 读写不符")
	if setting.get_int("SliceTest.int", 0) != 7:
		_failures.append("设置项 int 读写不符")
	if setting.get_float("SliceTest.float", 0.0) != 1.5:
		_failures.append("设置项 float 读写不符")
	if setting.get_string("SliceTest.string", "") != "text":
		_failures.append("设置项 string 读写不符")

	# JSON 往返后数字会变成浮点，这里只校验结构，不做逐值比较。
	var obj: Variant = setting.get_object("SliceTest.object")
	if not (obj is Dictionary) or not (obj as Dictionary).has("key"):
		_failures.append("设置项 object 读写不符")
	elif (obj as Dictionary)["key"].size() != 3:
		_failures.append("设置项 object 内容不符")

	if setting.get_string("SliceTest.missing", "fallback") != "fallback":
		_failures.append("设置项缺省值不符")

	if not setting.has_setting("SliceTest.int"):
		_failures.append("has_setting 未识别已写入的配置项")

	if not setting.remove_setting("SliceTest.int") or setting.has_setting("SliceTest.int"):
		_failures.append("remove_setting 未生效")

	for key in ["SliceTest.bool", "SliceTest.float", "SliceTest.string", "SliceTest.object"]:
		setting.remove_setting(key)


func _check_data_node() -> void:
	var data_node := GF.data_node()

	data_node.set_data("Player.Stats.HP", 100)
	data_node.set_data("Player/Name", "hero")

	if data_node.get_data("Player.Stats.HP") != 100:
		_failures.append("数据结点 . 分隔路径读写不符")
	if data_node.get_data("Player/Name") != "hero":
		_failures.append("数据结点 / 分隔路径读写不符")

	if data_node.get_data_node("Player.Stats") == null:
		_failures.append("数据结点中间路径未自动创建")
	if data_node.get_data_node("Player.Missing") != null:
		_failures.append("数据结点不存在的路径应返回 null")

	var stats := data_node.get_data_node("Player.Stats")
	if stats.full_name != "<Root>.Player.Stats":
		_failures.append("数据结点完整名称不符：%s" % stats.full_name)

	data_node.remove_node("Player.Stats")
	if data_node.get_data_node("Player.Stats") != null:
		_failures.append("remove_node 未生效")
	if data_node.get_data("Player/Name") != "hero":
		_failures.append("remove_node 误删了同级其他结点")

	data_node.clear()


func _check_task_pool() -> void:
	var pool := TaskPool.new()
	var agent := SliceTestTaskAgent.new()
	pool.add_agent(agent)
	if pool.total_agent_count != 1 or pool.free_agent_count != 1:
		_failures.append("任务代理注册后计数不符")

	# 优先级高的排在等待队列前面，同优先级保持先入先出。
	pool.add_task(_make_task(1, "low", 0))
	pool.add_task(_make_task(2, "high", 10))
	pool.add_task(_make_task(3, "mid", 5))
	pool.add_task(_make_task(4, "high", 10))

	var infos := pool.get_all_task_infos()
	var order: Array[int] = []
	for info in infos:
		order.append(info.serial_id)
	if order != [2, 4, 3, 1]:
		_failures.append("任务池优先级排序不符：%s" % [order])

	if pool.get_task_info(2).status != TaskStatus.Status.TODO:
		_failures.append("等待任务状态应为 TODO")
	if pool.get_task_infos("mid").size() != 1:
		_failures.append("按标签查询任务不符")

	# CAN_RESUME：任务移出等待队列，代理进入工作中。派发发生在轮询之后，本帧不轮询。
	pool.update(0.016, 0.016)
	if pool.waiting_task_count != 3 or pool.working_agent_count != 1 or pool.free_agent_count != 0:
		_failures.append("CAN_RESUME 后任务未进入工作中")
	if pool.get_task_info(2).status != TaskStatus.Status.DOING:
		_failures.append("工作中任务状态应为 DOING")
	if agent.update_count != 0:
		_failures.append("派发当帧不应轮询代理")

	pool.update(0.016, 0.016)
	if agent.update_count != 1:
		_failures.append("工作中代理未被轮询")

	# 暂停时既不轮询也不派发。
	pool.paused = true
	agent.task.done = true
	pool.update(0.016, 0.016)
	if agent.update_count != 1 or pool.working_agent_count != 1 or pool.waiting_task_count != 3:
		_failures.append("暂停期间任务池不应推进")
	pool.paused = false

	# 任务完成：代理归还后会在同一次 update 里被下一个等待任务复用。
	pool.update(0.016, 0.016)
	if pool.working_agent_count != 1 or pool.waiting_task_count != 2:
		_failures.append("任务完成后代理未复用")
	if pool.get_task_info(2) != null:
		_failures.append("已完成任务应出队")
	if pool.get_task_info(4).status != TaskStatus.Status.DOING:
		_failures.append("下一个任务应按优先级接替")

	# 接替的任务要到下一帧才被轮询。
	pool.update(0.016, 0.016)
	if agent.update_count != 2:
		_failures.append("接替后的代理未被轮询")

	# 运行中的任务可被移除，代理归还。
	if not pool.remove_task(4):
		_failures.append("remove_task 未找到工作中的任务")
	if pool.working_agent_count != 0 or pool.free_agent_count != 1 or agent.task != null:
		_failures.append("移除工作中任务后代理未归还")

	if pool.remove_tasks("mid") != 1 or pool.waiting_task_count != 1:
		_failures.append("remove_tasks 按标签移除不符")
	if pool.remove_all_tasks() != 1 or pool.waiting_task_count != 0:
		_failures.append("remove_all_tasks 未清空等待队列")

	pool.shutdown()

	# 开始状态：HAS_TO_WAIT 保留任务，DONE 与 UNKNOWN_ERROR 直接出队。
	var status_pool := TaskPool.new()
	var status_agent := SliceTestTaskAgent.new()
	status_pool.add_agent(status_agent)

	status_agent.start_status = StartTaskStatus.Status.HAS_TO_WAIT
	status_pool.add_task(_make_task(10, "wait", 0))
	status_pool.update(0.016, 0.016)
	if status_pool.waiting_task_count != 1 or status_pool.working_agent_count != 0 or status_pool.free_agent_count != 1:
		_failures.append("HAS_TO_WAIT 后任务应留在等待队列")

	status_agent.start_status = StartTaskStatus.Status.DONE
	status_pool.update(0.016, 0.016)
	if status_pool.waiting_task_count != 0 or status_pool.working_agent_count != 0:
		_failures.append("DONE 后任务未出队")

	status_agent.start_status = StartTaskStatus.Status.UNKNOWN_ERROR
	status_pool.add_task(_make_task(11, "error", 0))
	status_pool.update(0.016, 0.016)
	if status_pool.waiting_task_count != 0 or status_pool.working_agent_count != 0:
		_failures.append("UNKNOWN_ERROR 后任务未出队")

	status_pool.shutdown()


func _check_object_pool() -> void:
	var component := GF.object_pool()
	if component == null:
		_failures.append("对象池组件未注册")
		return

	var pool := component.create_object_pool(SliceTestObject, "test", false, INF, 2)
	if pool == null:
		_failures.append("创建对象池失败")
		return

	if not component.has_object_pool(SliceTestObject, "test"):
		_failures.append("对象池创建后应可查询")
	if component.get_object_pool(SliceTestObject, "test") != pool:
		_failures.append("对象池查询应返回同一实例")
	if pool.full_name != "SliceTestObject.test":
		_failures.append("对象池完整名称不符：%s" % pool.full_name)

	var a := SliceTestObject.create("a", RefCounted.new())
	var b := SliceTestObject.create("b", RefCounted.new())
	pool.register(a, false)
	pool.register(b, false)
	if pool.count != 2 or pool.can_release_count != 2:
		_failures.append("注册对象后计数不符")

	if not pool.can_spawn("a") or pool.can_spawn("missing"):
		_failures.append("can_spawn 判定不符")

	# 单次获取的对象在使用中不能被再次获取。
	if pool.spawn("a") != a or a.spawn_count != 1 or pool.spawn("a") != null:
		_failures.append("单次获取的对象不应被重复获取")

	pool.unspawn(a)
	if a.unspawn_count != 1 or pool.spawn("a") != a:
		_failures.append("回收后对象应可再次获取")
	pool.unspawn(a)

	# 加锁与自定义释放标记都会阻止释放。
	pool.set_locked(a, true)
	if pool.release_object(a):
		_failures.append("加锁对象不应被释放")
	pool.set_locked(a, false)
	a.can_release = false
	if pool.release_object(a):
		_failures.append("自定义释放标记为 false 的对象不应被释放")
	a.can_release = true

	# 容量收缩时按优先级升序释放。
	a.priority = 5
	b.priority = 1
	pool.capacity = 1
	if pool.count != 1 or b.release_count != 1 or a.release_count != 0:
		_failures.append("容量收缩时应释放低优先级对象")
	if pool.get_all_object_infos().size() != 1:
		_failures.append("对象信息数量不符")

	# 过期时间设置为 0 时，未使用对象立即过期。
	pool.expire_time = 0.0
	if pool.count != 0 or a.release_count != 1:
		_failures.append("过期对象未被释放")

	if not component.destroy_object_pool(SliceTestObject, "test"):
		_failures.append("销毁对象池失败")
	if component.has_object_pool(SliceTestObject, "test"):
		_failures.append("销毁后对象池仍可查询")

	# 允许多次获取。
	var multi := component.create_object_pool(SliceTestObject, "", true)
	var c := SliceTestObject.create("c", RefCounted.new())
	multi.register(c, false)
	if multi.spawn("c") != c or multi.spawn("c") != c or c.spawn_count != 2:
		_failures.append("多次获取的对象应可重复获取")
	multi.unspawn_all()
	if c.unspawn_count != 2 or multi.can_spawn("c") == false:
		_failures.append("unspawn_all 未回收全部对象")

	# 自动释放间隔：加锁对象在间隔到达前不会被释放。
	var timed := component.create_object_pool(SliceTestObject, "timed", false, 0.1, 1)
	var d := SliceTestObject.create("d", RefCounted.new())
	var e := SliceTestObject.create("e", RefCounted.new())
	d.locked = true
	e.locked = true
	timed.register(d, false)
	timed.register(e, false)
	if timed.count != 2:
		_failures.append("加锁对象不应在注册时被释放")
	d.locked = false
	timed.update(0.016, 0.05)
	if timed.count != 2:
		_failures.append("自动释放间隔未到达时不应释放")
	timed.update(0.016, 0.1)
	if timed.count != 1 or d.release_count != 1:
		_failures.append("自动释放间隔到达后应释放超出容量的对象")

	# 关闭时以 is_shutdown = true 释放全部对象。
	timed.shutdown()
	if e.release_count != 1 or not e.released_on_shutdown:
		_failures.append("对象池关闭时未释放剩余对象")

	component.destroy_object_pool(SliceTestObject, "")


func _check_web_request() -> void:
	if GF.web_request() == null:
		_failures.append("Web 请求组件未注册")

	var manager := WebRequestManager.new()
	var helper := SliceTestWebRequestAgentHelper.new()
	manager.add_web_request_agent_helper(helper)

	if manager.total_agent_count != 1 or manager.free_agent_count != 1:
		_failures.append("Web 请求代理数量不符")

	var successes: Array[WebRequestSuccessEventArgs] = []
	var failures: Array[WebRequestFailureEventArgs] = []
	manager.web_request_success.connect(func(e: WebRequestSuccessEventArgs) -> void: successes.append(e))
	manager.web_request_failure.connect(func(e: WebRequestFailureEventArgs) -> void: failures.append(e))

	# 立即完成的请求：派发当帧上报成功，下一帧归还代理。
	var serial_id := manager.add_web_request("http://example.com/a", "body", 0.0)
	if serial_id <= 0:
		_failures.append("增加 Web 请求任务失败")
	if manager.waiting_task_count != 1 or manager.get_web_request_info(serial_id).status != TaskStatus.Status.TODO:
		_failures.append("Web 请求任务应处于等待状态")

	manager.update(0.016, 0.016)
	if successes.size() != 1 or manager.working_agent_count != 1:
		_failures.append("Web 请求成功后应上报并保持工作中")
	if successes.size() == 1:
		var e := successes[0]
		if e.serial_id != serial_id or e.web_request_uri != "http://example.com/a" or e.response_code != 200 or e.body.size() != 3:
			_failures.append("Web 请求成功参数不符")
	if helper.last_uri != "http://example.com/a" or helper.last_post_data != "body":
		_failures.append("Web 请求参数未传给辅助器")

	manager.update(0.016, 0.016)
	if manager.working_agent_count != 0 or manager.free_agent_count != 1:
		_failures.append("Web 请求完成后代理未归还")

	# 超时：取消底层请求并上报失败，result 约定为 -1。
	helper.complete_immediately = false
	var resets_before_timeout := helper.reset_count
	var timeout_serial_id := manager.add_web_request("http://example.com/b", "", 0.1)
	manager.update(0.016, 0.05)
	if not failures.is_empty() or manager.working_agent_count != 1:
		_failures.append("请求派发后不应立即上报失败")

	manager.update(0.016, 0.06)
	if not failures.is_empty():
		_failures.append("未超时前不应上报失败")

	manager.update(0.016, 0.06)
	if failures.size() != 1 or helper.reset_count != resets_before_timeout + 1:
		_failures.append("超时后应取消请求并上报失败")
	if failures.size() == 1 and (failures[0].result != -1 or failures[0].serial_id != timeout_serial_id):
		_failures.append("超时失败参数不符")

	# 超时后的迟到完成信号应被忽略。
	helper.web_request_agent_helper_complete.emit("http://example.com/b", 0, 200, PackedStringArray(), PackedByteArray())
	if successes.size() != 1:
		_failures.append("迟到的完成信号不应被处理")

	if not manager.remove_web_request(timeout_serial_id):
		_failures.append("remove_web_request 未找到任务")
	if manager.working_agent_count != 0 or manager.free_agent_count != 1:
		_failures.append("移除任务后代理未归还")

	if manager.add_web_request("") != 0:
		_failures.append("空地址不应创建任务")

	manager.shutdown()
	helper.free()


func _check_download_counter() -> void:
	var counter := DownloadCounter.new(1.0, 10.0)
	if counter.current_speed != 0.0:
		_failures.append("下载计数器初始速度应为 0")

	counter.record_delta_length(100)
	counter.update(0.0, 1.0)
	if counter.current_speed != 100.0:
		_failures.append("下载计数器速度不符：%s" % counter.current_speed)

	# 节点已满一个更新间隔，新数据落到新节点，速度按累计字节与累计时间重算。
	counter.record_delta_length(300)
	counter.update(0.0, 1.0)
	if counter.current_speed != 200.0:
		_failures.append("跨节点后速度应为 200：%s" % counter.current_speed)

	# 超过记录间隔的节点被淘汰后速度归零。
	counter.update(0.0, 20.0)
	if counter.current_speed != 0.0:
		_failures.append("节点过期后速度应归零")

	counter.shutdown()


func _check_download() -> void:
	if GF.download() == null:
		_failures.append("下载组件未注册")
		return

	var manager := DownloadManager.new()
	var helper := SliceTestDownloadAgentHelper.new()
	manager.add_download_agent_helper(helper)
	manager.flush_size = 8

	if manager.total_agent_count != 1 or manager.free_agent_count != 1:
		_failures.append("下载代理数量不符")

	var starts: Array[DownloadStartEventArgs] = []
	var updates: Array[DownloadUpdateEventArgs] = []
	var successes: Array[DownloadSuccessEventArgs] = []
	var failures: Array[DownloadFailureEventArgs] = []
	manager.download_start.connect(func(e: DownloadStartEventArgs) -> void: starts.append(e))
	manager.download_update.connect(func(e: DownloadUpdateEventArgs) -> void: updates.append(e))
	manager.download_success.connect(func(e: DownloadSuccessEventArgs) -> void: successes.append(e))
	manager.download_failure.connect(func(e: DownloadFailureEventArgs) -> void: failures.append(e))

	var path := "user://SliceTest/download.bin"
	var downloading := path + ".download"
	var whole := PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
	_remove_file(path)
	_remove_file(downloading)

	# 全新下载：派发当帧上报开始，辅助器不带起始位置。
	var serial_id := manager.add_download(path, "http://example.com/a", "tag", 0, "user")
	if serial_id <= 0:
		_failures.append("增加下载任务失败")
	if manager.waiting_task_count != 1 or manager.get_download_info(serial_id).status != TaskStatus.Status.TODO:
		_failures.append("下载任务应处于等待状态")

	manager.update(0.016, 0.016)
	if starts.size() != 1 or helper.last_uri != "http://example.com/a" or helper.last_from_position != -1:
		_failures.append("下载开始事件或辅助器参数不符")
	if starts.size() == 1 and (starts[0].serial_id != serial_id or starts[0].current_length != 0 or starts[0].user_data != "user"):
		_failures.append("下载开始事件参数不符")
	if manager.working_agent_count != 1:
		_failures.append("下载任务未进入工作中")

	helper.push(whole)
	if updates.size() != 1 or updates[0].current_length != 10:
		_failures.append("下载更新事件不符")

	manager.update(0.016, 0.016)
	if manager.current_speed <= 0.0:
		_failures.append("下载速度未统计")

	helper.complete(10)
	if successes.size() != 1 or successes[0].current_length != 10:
		_failures.append("下载成功事件不符")
	if _read_file(path) != whole:
		_failures.append("下载文件内容不符")
	if FileAccess.file_exists(downloading):
		_failures.append("下载完成后断点文件应被移除")

	manager.update(0.016, 0.016)
	if manager.working_agent_count != 0 or manager.free_agent_count != 1:
		_failures.append("下载完成后代理未归还")

	# 断点续传：已有的断点文件决定起始位置，完成后与新数据拼接。
	_remove_file(path)
	_write_file(downloading, PackedByteArray([1, 2, 3, 4]))
	serial_id = manager.add_download(path, "http://example.com/b")
	manager.update(0.016, 0.016)
	if helper.last_from_position != 4 or starts[starts.size() - 1].current_length != 4:
		_failures.append("断点续传起始位置不符")

	helper.push(PackedByteArray([5, 6, 7, 8, 9, 10]))
	helper.complete(6)
	if _read_file(path) != whole:
		_failures.append("断点续传后文件内容不符")
	manager.update(0.016, 0.016)

	# 失败但保留断点文件，便于重试续传。
	_remove_file(path)
	_remove_file(downloading)
	serial_id = manager.add_download(path, "http://example.com/c")
	manager.update(0.016, 0.016)
	helper.push(PackedByteArray([1, 2, 3]))
	helper.fail(false, "network error")
	if failures.size() != 1 or failures[0].error_message != "network error":
		_failures.append("下载失败事件不符")
	if not FileAccess.file_exists(downloading) or FileAccess.file_exists(path):
		_failures.append("下载失败时应保留断点文件")
	manager.update(0.016, 0.016)

	# 失败并删除断点文件。
	serial_id = manager.add_download(path, "http://example.com/d")
	manager.update(0.016, 0.016)
	helper.push(PackedByteArray([1, 2, 3]))
	helper.fail(true, "range error")
	if FileAccess.file_exists(downloading):
		_failures.append("delete_downloading 为 true 时应删除断点文件")
	manager.update(0.016, 0.016)

	# 落盘字节数与完成长度不一致时报错并丢弃断点文件。
	serial_id = manager.add_download(path, "http://example.com/e")
	manager.update(0.016, 0.016)
	helper.push(PackedByteArray([1, 2, 3]))
	helper.complete(9)
	if failures[failures.size() - 1].error_message != "Internal download error.":
		_failures.append("长度不一致时应报错")
	if FileAccess.file_exists(downloading):
		_failures.append("长度不一致时应删除断点文件")
	manager.update(0.016, 0.016)

	# 超时：派发帧不轮询，之后按真实流逝时间累计。
	var failures_before_timeout := failures.size()
	manager.timeout = 0.1
	serial_id = manager.add_download(path, "http://example.com/f")
	manager.update(0.016, 0.016)
	manager.update(0.016, 0.05)
	if failures.size() != failures_before_timeout:
		_failures.append("未超时前不应上报失败")

	manager.update(0.016, 0.06)
	if failures.size() != failures_before_timeout + 1 or failures[failures.size() - 1].error_message != "Timeout.":
		_failures.append("超时后应上报失败")
	manager.update(0.016, 0.016)
	manager.timeout = 30.0

	# 移除工作中任务，代理归还。
	serial_id = manager.add_download(path, "http://example.com/g")
	manager.update(0.016, 0.016)
	if not manager.remove_download(serial_id):
		_failures.append("remove_download 未找到任务")
	if manager.working_agent_count != 0 or manager.free_agent_count != 1:
		_failures.append("移除下载任务后代理未归还")

	manager.add_download(path, "http://example.com/h", "batch")
	manager.add_download(path, "http://example.com/i", "batch")
	if manager.remove_downloads("batch") != 2 or manager.waiting_task_count != 0:
		_failures.append("remove_downloads 按标签移除不符")

	if manager.add_download("", "http://example.com/j") != 0:
		_failures.append("空路径不应创建任务")
	if manager.add_download(path, "") != 0:
		_failures.append("空地址不应创建任务")

	manager.shutdown()
	helper.free()
	_remove_file(path)
	_remove_file(downloading)


const TEST_ASSET := "res://TheGame/MainPack/Themes/MainThemes.tres"
const TEST_BINARY := "res://TheGame/DataTables/GameConfigs/ui_tbuiformconfig.bytes"
const TEST_SCENE := "res://TheGame/Scenes/Map.tscn"
const TEST_EXTRA_SCENE := "user://SliceTestScene.tscn"
const TEST_ENTITY_SCENE := "user://SliceTestEntity.tscn"
const TEST_ENTITY_GROUP := "SliceTest"
const TEST_UI_FORM := "user://SliceTestUIForm.tscn"
const TEST_UI_GROUP := "SliceTestUI"
const TEST_UI_GROUP_DEPTH := 7
const TEST_SOUND_ASSET := "res://TheGame/Audios/Music/Menu.wav"
const TEST_SOUND_GROUP := "SliceTestSound"


func _check_pack_version_list() -> void:
	var json := """{"Version":"2.3.0","MinAppVersion":"1.0.0","ForceUpdate":true,"Packs":[{"Name":"config","Size":100,"Hash":"%s","Url":"http://h/config.pck","Type":1}]}""" % "a".repeat(64)
	var list := PackVersionList.from_json(json)
	if list == null or list.version != "2.3.0" or not list.force_update or list.min_app_version != "1.0.0":
		_failures.append("版本清单 JSON 解析不符")
	elif list.packs.size() != 1 or list.packs[0].name != "config" or list.packs[0].type != PackVersionList.PackType.CONFIG:
		_failures.append("版本清单子包解析不符")
	elif not list.validate().is_empty():
		_failures.append("合法版本清单不应校验失败")

	if PackVersionList.from_json("{not json") != null:
		_failures.append("非法 JSON 应返回 null")
	if PackVersionList.from_json("") != null:
		_failures.append("空 JSON 应返回 null")

	var invalid := PackVersionList.from_json("""{"Version":"1.0.0","Packs":[{"Name":"a","Size":1,"Hash":"short"}]}""")
	if invalid == null or invalid.validate().is_empty():
		_failures.append("哈希长度非法时应校验失败")

	var duplicated := PackVersionList.from_json("""{"Version":"1.0.0","Packs":[{"Name":"a","Size":1,"Hash":"%s"},{"Name":"a","Size":1,"Hash":"%s"}]}""" % ["b".repeat(64), "c".repeat(64)])
	if duplicated == null or not duplicated.validate().contains("重复"):
		_failures.append("重复包名时应校验失败")

	if PackVersionList.new("1.0.0").validate().is_empty():
		_failures.append("空包列表应校验失败")

	# 序列化再解析必须还原。
	var restored := PackVersionList.from_dict(list.to_dict())
	if restored.version != list.version or restored.packs.size() != 1 or restored.packs[0].hash != list.packs[0].hash:
		_failures.append("版本清单往返不一致")


func _check_config() -> void:
	var tables := ConfigSystem.get_tables()
	if tables == null:
		_failures.append("配置表加载失败")
		return

	var ui_forms := tables.tb_ui_form_config.data_list
	if ui_forms.size() != 4 or ui_forms[0].asset_path != ResourcesCollectionConstant.UIs_MenuForm:
		_failures.append("界面配置表内容不符")
	elif tables.tb_ui_form_config.get_config(2).ui_form_id != UIFormId.MAIN_FORM:
		_failures.append("界面配置表按主键查询不符")
	elif tables.tb_character_config.get_or_default(99) != null:
		_failures.append("角色配置表缺失主键应返回 null")

	var characters := tables.tb_character_config.data_list
	if characters.size() != 2 or characters[0].hp != 100 or not is_equal_approx(characters[0].atk_speed, 2.0):
		_failures.append("角色配置表内容不符")

	var entities := tables.tb_entity_config.data_list
	if entities.size() != 4 or entities[1].entity_id != EntityId.GAN_TAN or entities[1].entity_group_name != "Bullet":
		_failures.append("实体配置表内容不符")

	var levels := tables.tb_level_config.data_list
	if levels.size() != 3:
		_failures.append("关卡配置表条数不符")
	else:
		var level := levels[0]
		if level.level != "1-1" or level.map != ResourcesCollectionConstant.Scenes_Map:
			_failures.append("关卡配置表内容不符")
		elif level.waves.size() != 8 or level.waves[0].num != 1:
			_failures.append("关卡波次解析不符")
		elif level.pos != Vector3.ONE:
			_failures.append("关卡坐标解析不符")

	var buf := ByteBuf.new()
	buf.write_int(-123456)
	buf.write_sint(-77)
	buf.write_long(-9007199254740993)
	buf.write_float(-1.5)
	buf.write_string("关卡配置")
	buf.write_vector3(Vector3(1.5, -2.0, 3.25))
	buf.reader_index = 0
	if buf.read_int() != -123456 or buf.read_sint() != -77 or buf.read_long() != -9007199254740993:
		_failures.append("缓冲区整数往返不符")
	if not is_equal_approx(buf.read_float(), -1.5) or buf.read_string() != "关卡配置":
		_failures.append("缓冲区浮点与字符串往返不符")
	if buf.read_vector3() != Vector3(1.5, -2.0, 3.25):
		_failures.append("缓冲区向量往返不符")

	if ExternalTypeUtil.new_vector3(ConfigVector3.new()) != Vector3.ZERO:
		_failures.append("外部类型转换不符")


func _check_utility() -> void:
	if StringExtension.format_bytes(512) != "512B" or StringExtension.format_bytes(1536) != "1.5KB":
		_failures.append("format_bytes 不符")
	if StringExtension.format_bytes(1024 * 1024 * 3) != "3.0MB":
		_failures.append("format_bytes MB 不符")
	if StringExtension.color_string("hi", "red") != "[color=#red]hi[/color]":
		_failures.append("color_string 不符")
	if StringExtension.color_string(7, Color.RED) != "[color=#ff0000ff]7[/color]":
		_failures.append("color_string 颜色参数不符")

	if NodeUtility.compare_versions("1.2.3", "1.2.3") != 0 or NodeUtility.compare_versions("1.3", "1.2.9") != 1:
		_failures.append("compare_versions 不符")
	if NodeUtility.compare_versions("1.0", "1.0.1") != -1 or NodeUtility.compare_versions("", "1.0") != -1:
		_failures.append("compare_versions 短版本不符")
	if NodeUtility.get_app_version().is_empty():
		_failures.append("get_app_version 不应为空")

	if LayerMask.name_to_layer_2d("Enemy") != 2 or LayerMask.layer_to_mask_2d("Enemy") != 2:
		_failures.append("LayerMask 名称转掩码不符")
	if LayerMask.layer_to_mask_2d("Ignore") != 1 << 31 or LayerMask.layer_to_mask_2d("Missing") != 0:
		_failures.append("LayerMask 边界层不符")
	if LayerMask.layer_to_mask_2d(["Player", "Enemy"]) != 3 or LayerMask.layer_to_name_2d(1) != "Player":
		_failures.append("LayerMask 多层与反查不符")

	var path := "user://SliceTest/utility.bin"
	_write_file(path, PackedByteArray([1, 2, 3]))
	if NodeUtility.compute_sha256(path) != "039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81":
		_failures.append("compute_sha256 不符")
	if not NodeUtility.compute_sha256("user://SliceTest/nope.bin").is_empty():
		_failures.append("compute_sha256 缺失文件应返回空字符串")
	_remove_file(path)


func _check_archive_cipher() -> void:
	const KEY := "GodotGameFramework"
	const SALT := "maImBRos/Zpk6zzV9oG7dA=="

	# PBKDF2-HMAC-SHA256 与 Rfc2898DeriveBytes 的参考值一致。
	if Rijindael._derive_key(KEY, SALT).hex_encode() != "f150274acdec88dbd026247e96decd7855a0654478720b440dd6bedf4a5aa59e":
		_failures.append("PBKDF2 派生密钥不符")

	# FIPS-197 AES-256 单块向量。
	var fips_key := PackedByteArray()
	for i in 32:
		fips_key.append(i)
	var round_keys := Aes._expand_key(fips_key)
	var block := PackedByteArray()
	block.resize(16)
	for i in 16:
		block[i] = i * 0x11
	var encrypted := Aes._encrypt_block(round_keys, block)
	if encrypted.hex_encode() != "8ea2b7ca516745bfeafc49904b496089":
		_failures.append("AES 单块向量不符")
	if Aes._decrypt_block(round_keys, encrypted) != block:
		_failures.append("AES 单块解密不符")

	var plain := "存档数据 {\"score\": 42} 你好"
	var cipher := Rijindael.encrypt(plain, KEY, SALT)
	if cipher.is_empty():
		_failures.append("Rijindael 加密失败")
	elif Rijindael.decrypt(cipher, KEY, SALT) != plain:
		_failures.append("Rijindael 往返不符")
	elif Rijindael.encrypt(plain, KEY, SALT) == cipher:
		_failures.append("随机 IV 应使两次密文不同")

	if not Rijindael.decrypt(cipher, "wrong-key", SALT).is_empty():
		_failures.append("错误密钥应解密失败")
	if not Rijindael.encrypt(plain, KEY, "short").is_empty():
		_failures.append("过短盐值应被拒绝")
	if not Rijindael.encrypt(plain, "", SALT).is_empty():
		_failures.append("空密钥应被拒绝")
	if Rijindael.generate_iv().length() != 24:
		_failures.append("generate_iv 长度不符")


const ARCHIVE_SETTING := "res://TheGame/MainPack/Resources/ArchiveSetting.tres"


func _check_archive_system() -> void:
	var loaded := ResourceLoader.load(ARCHIVE_SETTING) as ArchiveSetting
	if loaded == null:
		_failures.append("ArchiveSetting 资源加载失败")
		return
	if loaded.folder != "GameData" or loaded.salt != "maImBRos/Zpk6zzV9oG7dA==":
		_failures.append("ArchiveSetting 资源内容不符")

	var setting := ArchiveSetting.new()
	setting.folder = "SliceTestArchive"
	setting.enable_aes_encryption = true
	setting.key = "SliceTestKey"
	setting.salt = "maImBRos/Zpk6zzV9oG7dA=="
	_remove_archive_files(setting.folder)

	var system := ArchiveSystem.new(GameCatalogue, GameData, setting)
	system.load()
	if system.catalogues.size() != 1 or system.current_catalogue == null or system.current_data == null:
		_failures.append("首次存档未自动创建")
		return

	var first_id := system.current_catalogue.unit_id
	if first_id <= 0:
		_failures.append("存档单位ID应大于 0")

	var catalogue_file := "%s/Catalogue.sav" % setting.folder
	if not EasySave.exists_in_user(catalogue_file):
		_failures.append("存档目录文件未写入")
	elif FileAccess.get_file_as_string("user://" + catalogue_file).contains("UnitId"):
		_failures.append("加密存档不应落盘明文")

	var data := system.current_data as GameData
	data.score = 42
	var actor := ActorData.new()
	actor.hp = 30
	actor.max_hp = 100
	data.actors.append(actor)
	system.overwrite()

	# 重新打开必须还原数据。
	var reopened := ArchiveSystem.new(GameCatalogue, GameData, setting)
	reopened.load()
	if reopened.catalogues.size() != 1 or reopened.current_catalogue.unit_id != first_id:
		_failures.append("重新加载存档目录不符")
	else:
		var restored := reopened.current_data as GameData
		if restored == null:
			_failures.append("重新加载存档数据失败")
		elif restored.score != 42 or restored.unit_id != first_id:
			_failures.append("存档数据往返不符")
		elif restored.actors.size() != 1 or restored.actors[0].hp != 30 or restored.actors[0].max_hp != 100:
			_failures.append("存档角色数据往返不符")

	# 目录条目只在新建与删除时落盘，这里单独校验它的序列化。
	var entry := GameCatalogue.new()
	entry.unit_id = 5
	entry.name = "slot-1"
	var restored_entry := GameCatalogue.new()
	restored_entry.from_dict(entry.to_dict())
	if restored_entry.unit_id != 5 or restored_entry.name != "slot-1":
		_failures.append("存档目录条目往返不符")

	# 新建第二个存档后默认加载最新一条。
	# 单位ID取秒级时间戳，同一秒内连续新建的存档会共用同一个ID。
	reopened.save()
	if reopened.catalogues.size() != 2:
		_failures.append("新建存档后目录数量不符")
	var second_id := reopened.current_catalogue.unit_id

	reopened.load()
	if reopened.current_catalogue.unit_id != second_id:
		_failures.append("默认应加载最新存档")

	reopened.load_unit(first_id)
	if reopened.current_catalogue.unit_id != first_id or reopened.current_data == null:
		_failures.append("按单位ID加载存档不符")

	# 不存在的单位ID不应改动当前存档。
	var active := reopened.current_catalogue
	reopened.load_unit(999)
	reopened.save_to(999)
	if reopened.current_catalogue != active:
		_failures.append("不存在的单位ID不应切换当前存档")

	# 删除当前存档：目录回退到剩余最后一条，当前数据清空。
	var first_data_file := "user://%s/Data/%d.sav" % [setting.folder, first_id]
	reopened.delete_unit(first_id)
	if reopened.catalogues.size() != 1 or reopened.current_catalogue.unit_id != second_id or reopened.current_data != null:
		_failures.append("删除存档后状态不符")
	if FileAccess.file_exists(first_data_file):
		_failures.append("删除存档后数据文件应被移除")

	# 存档存在但读取失败时必须拒绝覆盖。
	_write_text_file("user://" + catalogue_file, "not-json")
	var corrupted := ArchiveSystem.new(GameCatalogue, GameData, setting)
	corrupted.load()
	if not corrupted.catalogues.is_empty() or corrupted.current_data != null:
		_failures.append("损坏的存档目录不应被静默覆盖")
	if FileAccess.get_file_as_string("user://" + catalogue_file) != "not-json":
		_failures.append("损坏的存档目录文件被改写")
	_remove_archive_files(setting.folder)

	# 未加密路径往返。
	var plain_setting := ArchiveSetting.new()
	plain_setting.folder = "SliceTestArchivePlain"
	_remove_archive_files(plain_setting.folder)

	var plain := ArchiveSystem.new(GameCatalogue, GameData, plain_setting)
	plain.load()
	(plain.current_data as GameData).score = 7
	plain.overwrite()

	var plain_again := ArchiveSystem.new(GameCatalogue, GameData, plain_setting)
	plain_again.load()
	if plain_again.current_data == null or (plain_again.current_data as GameData).score != 7:
		_failures.append("未加密存档往返不符")
	if not FileAccess.get_file_as_string("user://%s/Catalogue.sav" % plain_setting.folder).contains("UnitId"):
		_failures.append("未加密存档应落盘明文 JSON")
	_remove_archive_files(plain_setting.folder)


func _check_localization() -> void:
	if Language.NAMES.size() != 51 or Language.Value.VIETNAMESE != 50:
		_failures.append("语言枚举数量不符")
	if Language.get_language_name(Language.Value.ENGLISH) != "English" or Language.from_language_name("ChineseSimplified") != Language.Value.CHINESE_SIMPLIFIED:
		_failures.append("语言名称往返不符")
	if Language.from_language_name("Nope") != Language.Value.UNSPECIFIED or Language.get_language_name(99) != "":
		_failures.append("未知语言名称处理不符")

	if Language.get_locale(Language.Value.CHINESE_SIMPLIFIED) != "zh_CN" or Language.get_locale(Language.Value.UNSPECIFIED) != "en":
		_failures.append("语言 locale 映射不符")
	if Language.from_locale("zh_TW") != Language.Value.CHINESE_TRADITIONAL or Language.from_locale("zh-CN") != Language.Value.CHINESE_SIMPLIFIED:
		_failures.append("中文区域判定不符")
	if Language.from_locale("pt_BR") != Language.Value.PORTUGUESE_BRAZIL or Language.from_locale("pt") != Language.Value.PORTUGUESE_PORTUGAL:
		_failures.append("葡萄牙语区域判定不符")
	if Language.from_locale("ja_JP") != Language.Value.JAPANESE or Language.from_locale("xx") != Language.Value.ENGLISH or Language.from_locale("") != Language.Value.ENGLISH:
		_failures.append("locale 回退不符")

	var manager := LocalizationManager.new()
	manager.set_localization_helper(DefaultLocalizationHelper.new())
	var text := "#注释\r\n\t1\tHello\t你好 {0}\r\n\r\n短行\r\n\t2\tEmpty\t\n\t3\t\t无键\n"
	if not manager.parse_data(text):
		_failures.append("字典文本解析失败")
	if manager.dictionary_count != 2:
		_failures.append("字典条目数量不符：%d" % manager.dictionary_count)
	if manager.get_string("Hello", ["世界"]) != "你好 世界" or manager.get_string("Empty") != "":
		_failures.append("字典取值不符")
	if manager.get_string("Missing") != "<NoKey>Missing":
		_failures.append("缺失键返回值不符")
	if manager.get_raw_string("Missing") != null or not manager.has_raw_string("Hello"):
		_failures.append("原始字典查询不符")
	if manager.add_raw_string("Hello", "x") or not manager.add_raw_string("New", "y"):
		_failures.append("新增字典条目判定不符")
	if not manager.remove_raw_string("New") or manager.remove_raw_string("New"):
		_failures.append("移除字典条目判定不符")
	if manager.parse_data("\t1\tHello\t重复\n"):
		_failures.append("重复键应使解析失败")
	manager.remove_all_raw_strings()
	if manager.dictionary_count != 0:
		_failures.append("清空字典未生效")
	manager.shutdown()

	var component := GF.localization()
	if component == null:
		_failures.append("本地化组件未注册")
		return

	var names := component.get_localization_file_names()
	if names != PackedStringArray(["ChineseSimplified", "English"]):
		_failures.append("本地化文件名不符：%s" % [names])

	component.language = Language.Value.UNSPECIFIED
	if component.language != Language.Value.UNSPECIFIED:
		_failures.append("未指定语言不应被接受")

	GF.event().subscribe(OnLanagueChangeEventArgs.ID, _on_language_changed)

	component.language = Language.Value.CHINESE_SIMPLIFIED
	if component.language != Language.Value.CHINESE_SIMPLIFIED or component.dictionary_count != 8:
		_failures.append("中文字典加载不符：%d" % component.dictionary_count)
	if component.get_string("StartGame") != "开始游戏" or component.has_raw_string("Key"):
		_failures.append("中文字典内容不符")
	if TranslationServer.get_locale() != "zh_CN" or TranslationServer.tr("StartGame") != "开始游戏":
		_failures.append("TranslationServer 中文桥接不符")
	if GF.setting().get_int("Language", -1) != Language.Value.CHINESE_SIMPLIFIED:
		_failures.append("语言未写入设置")

	component.language = Language.Value.ENGLISH
	if component.get_string("StartGame") != "Start" or component.dictionary_count != 8:
		_failures.append("英文字典加载不符：%d" % component.dictionary_count)
	if TranslationServer.tr("StartGame") != "Start":
		_failures.append("TranslationServer 英文桥接不符")


func _check_resource_sync() -> void:
	var manager := ResourceManager.new()
	var helper := DefaultResourceLoadHelper.new()
	manager.set_resource_load_helper(helper)

	if manager.has_asset(TEST_ASSET) != HasAssetResult.Result.ASSET_ON_DISK:
		_failures.append("已存在的资源应返回 ASSET_ON_DISK")
	if manager.has_asset(TEST_BINARY) != HasAssetResult.Result.BINARY_ON_DISK:
		_failures.append("已存在的二进制应返回 BINARY_ON_DISK")
	if manager.has_asset("res://nope.tres") != HasAssetResult.Result.NOT_EXIST:
		_failures.append("不存在的资源应返回 NOT_EXIST")
	if manager.has_asset("") != HasAssetResult.Result.NOT_EXIST:
		_failures.append("空资源名应返回 NOT_EXIST")

	var expected := FileAccess.get_file_as_bytes(TEST_BINARY)
	if manager.get_binary_length(TEST_BINARY) != expected.size() or manager.get_binary_length("res://nope.bytes") != -1:
		_failures.append("get_binary_length 不符")

	# 同步加载二进制。
	var results: Array = []
	var binary_callbacks := LoadBinaryCallbacks.new(
		func(_name: String, bytes: Variant, _duration: float, _data: Variant) -> void: results.append(bytes),
		func(_name: String, _status: LoadResourceStatus.Status, message: String, _data: Variant) -> void: results.append(message))
	manager.load_binary(TEST_BINARY, binary_callbacks, null)
	if results.size() != 1 or results[0] != expected:
		_failures.append("同步加载二进制不符")

	# 缺失文件必须走失败回调，不能静默挂起。
	results.clear()
	manager.load_binary("res://nope.bytes", binary_callbacks, null)
	if results.size() != 1 or not (results[0] is String):
		_failures.append("同步加载缺失二进制应上报失败")

	# 非法资源名走失败回调。
	var asset_results: Array = []
	var asset_callbacks := LoadAssetCallbacks.new(
		func(_name: String, _asset: Variant, _duration: float, _data: Variant) -> void: asset_results.append("ok"),
		func(_name: String, status: LoadResourceStatus.Status, _message: String, _data: Variant) -> void: asset_results.append(status))
	manager.load_asset("", 0, asset_callbacks, null)
	manager.load_asset("res://nope.tres", 0, asset_callbacks, null)
	if asset_results != [LoadResourceStatus.Status.NOT_EXIST, LoadResourceStatus.Status.NOT_EXIST]:
		_failures.append("非法资源名应上报 NOT_EXIST")

	# 代理数量设置应幂等。
	manager.set_load_asset_agent_count(2)
	manager.set_load_asset_agent_count(2)
	manager.set_load_binary_agent_count(1)
	manager.set_load_binary_agent_count(1)
	if manager.total_asset_agent_count != 2 or manager.total_binary_agent_count != 1:
		_failures.append("加载代理数量设置不幂等")

	manager.shutdown()
	helper.free()


func _check_resource_async() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var manager := ResourceManager.new()
	var helper := DefaultResourceLoadHelper.new()
	tree.root.add_child(helper)
	manager.set_resource_load_helper(helper)
	manager.set_load_asset_agent_count(1)
	manager.set_load_binary_agent_count(1)

	var expected := FileAccess.get_file_as_bytes(TEST_BINARY)
	var asset_results: Array = []
	var binary_results: Array = []

	manager.load_asset(TEST_ASSET, 0, LoadAssetCallbacks.new(
		func(_name: String, asset: Variant, _duration: float, _data: Variant) -> void: asset_results.append(asset),
		func(_name: String, _status: LoadResourceStatus.Status, message: String, _data: Variant) -> void: asset_results.append(message)), null)

	manager.load_binary_async(TEST_BINARY, LoadBinaryCallbacks.new(
		func(_name: String, bytes: Variant, _duration: float, _data: Variant) -> void: binary_results.append(bytes),
		func(_name: String, _status: LoadResourceStatus.Status, message: String, _data: Variant) -> void: binary_results.append(message)), null)

	if manager.waiting_asset_task_count != 1 or manager.waiting_binary_task_count != 1:
		_failures.append("异步任务未进入等待队列")

	manager.update(0.016, 0.016)
	if manager.working_asset_agent_count != 1 or manager.working_binary_agent_count != 1:
		_failures.append("异步任务未进入工作队列")

	for i in 120:
		if not asset_results.is_empty() and not binary_results.is_empty():
			break
		manager.update(0.016, 0.016)
		await tree.process_frame

	# 任务完成后要到下一次轮询才会归还代理。
	manager.update(0.016, 0.016)

	if asset_results.size() != 1 or not (asset_results[0] is Resource):
		_failures.append("异步加载资源失败：%s" % asset_results)
	if binary_results.size() != 1 or binary_results[0] != expected:
		_failures.append("异步加载二进制失败：%s" % binary_results)
	if manager.working_asset_agent_count != 0 or manager.free_asset_agent_count != 1:
		_failures.append("异步加载完成后代理未归还")

	manager.shutdown()
	helper.free()


func _check_scene() -> void:
	var component := GF.scene()
	if component == null:
		_failures.append("场景组件未注册")
		return

	if SceneComponent.get_scene_name("") != "Scene" or SceneComponent.get_scene_name(TEST_SCENE) != "Map":
		_failures.append("场景名提取不符")
	if SceneComponent.get_scene_name("res://a.b/c") != "c" or SceneComponent.get_scene_name("abc") != "abc":
		_failures.append("场景名提取边界不符")

	_write_text_file(TEST_EXTRA_SCENE, "[gd_scene format=3]\n\n[node name=\"SliceTestScene\" type=\"Node2D\"]\n")

	GF.event().subscribe(LoadSceneSuccessEventArgs.ID, _on_scene_success)
	GF.event().subscribe(LoadSceneFailureEventArgs.ID, _on_scene_failure)
	GF.event().subscribe(UnloadSceneSuccessEventArgs.ID, _on_scene_unload)

	var tree := Engine.get_main_loop() as SceneTree

	# 资源不存在时失败回调同步触发，等待器必须立即完结而不是挂起。
	var missing := await component.load_scene_async("res://nope.tscn")
	if missing != null or component.is_scene_loading("res://nope.tscn") or component.is_scene_loaded("res://nope.tscn"):
		_failures.append("加载不存在的场景应失败")

	var map := await component.load_scene_async(TEST_SCENE)
	if map == null or map.name != "Map" or map.get_parent() != component:
		_failures.append("场景加载失败：%s" % map)
		return

	if not component.is_scene_loaded(TEST_SCENE) or component.get_loaded_scene(TEST_SCENE) != map:
		_failures.append("场景加载状态不符")

	var duplicated := await component.load_scene_async(TEST_SCENE, LoadSceneMode.Mode.ADDITIVE)
	if duplicated != null:
		_failures.append("重复加载同一场景应被拒绝")

	var extra := await component.load_scene_async(TEST_EXTRA_SCENE, LoadSceneMode.Mode.ADDITIVE)
	if extra == null or not component.is_scene_loaded(TEST_SCENE) or not component.is_scene_loaded(TEST_EXTRA_SCENE):
		_failures.append("叠加加载场景失败")

	var reloaded := await component.load_scene_async(TEST_SCENE)
	if reloaded == null or reloaded == map:
		_failures.append("单场景模式重新加载失败")
	if component.is_scene_loaded(TEST_EXTRA_SCENE):
		_failures.append("单场景模式未卸载已加载场景")

	await tree.process_frame
	await tree.process_frame
	if is_instance_valid(map) or is_instance_valid(extra):
		_failures.append("卸载的场景实例未被释放")

	component.unload_scene(TEST_SCENE)
	if component.is_scene_loaded(TEST_SCENE) or component.get_loaded_scene(TEST_SCENE) != null:
		_failures.append("卸载场景后状态不符")

	# 事件延迟到下一帧分发，等几帧再统计次数。
	for i in 3:
		await tree.process_frame

	if is_instance_valid(reloaded):
		_failures.append("显式卸载的场景实例未被释放")
	if _scene_success != 3 or _scene_failure != 1 or _scene_unload != 3:
		_failures.append("场景事件次数不符：%d/%d/%d" % [_scene_success, _scene_failure, _scene_unload])

	_remove_file(TEST_EXTRA_SCENE)


func _check_entity() -> void:
	var component := GF.entity()
	if component == null:
		_failures.append("实体组件未注册")
		return

	_write_text_file(TEST_ENTITY_SCENE, "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://TheGame/MainPack/Scripts/Entity/slice_test_entity.gd\" id=\"1_e\"]\n\n[node name=\"SliceTestEntity\" type=\"Node2D\"]\nscript = ExtResource(\"1_e\")\n")

	if not component.add_entity_group(TEST_ENTITY_GROUP, 60.0, 16, 60.0, 0):
		_failures.append("添加实体组失败")
		return

	if component.add_entity_group(TEST_ENTITY_GROUP, 60.0, 16, 60.0, 0):
		_failures.append("重复添加实体组应被拒绝")

	GF.event().subscribe(ShowEntitySuccessEventArgs.ID, _on_entity_success)
	GF.event().subscribe(ShowEntityFailureEventArgs.ID, _on_entity_failure)
	GF.event().subscribe(HideEntityCompleteEventArgs.ID, _on_entity_hide)

	var tree := Engine.get_main_loop() as SceneTree
	var group := component.get_entity_group(TEST_ENTITY_GROUP)
	if group == null or group.entity_count != 0:
		_failures.append("实体组初始状态不符")

	# 资源不存在时失败回调同步触发，等待器必须立即完结而不是挂起。
	var missing: Variant = await component.show_entity_async(99, "res://nope.tscn", TEST_ENTITY_GROUP)
	if missing != null or component.is_loading_entity(99) or component.has_entity(99):
		_failures.append("显示不存在的实体应失败")

	var first := await component.show_entity_async(1, TEST_ENTITY_SCENE, TEST_ENTITY_GROUP, 0, "user") as SliceTestEntity
	if first == null:
		_failures.append("显示实体失败")
		return

	if first.id != 1 or first.entity_asset_name != TEST_ENTITY_SCENE or not first.is_new_instance or not first.is_shown:
		_failures.append("实体初始化不符")
	if first.user_data != "user" or first.entity_group != group or first.get_parent() != group.helper:
		_failures.append("实体初始化参数不符")
	if not component.has_entity(1) or component.get_entity(1) != first or not component.is_valid_entity(first):
		_failures.append("实体查询不符")
	if component.get_entity_by_asset_name(TEST_ENTITY_SCENE) != first or component.get_entities(TEST_ENTITY_SCENE).size() != 1:
		_failures.append("按资源名查询实体不符")

	var duplicated: Variant = await component.show_entity_async(1, TEST_ENTITY_SCENE, TEST_ENTITY_GROUP)
	if duplicated != null:
		_failures.append("重复实体编号应被拒绝")

	await tree.process_frame
	if first.update_count == 0:
		_failures.append("实体轮询未生效")

	component.hide_entity(1)
	if component.has_entity(1) or not first.is_hidden:
		_failures.append("隐藏实体后状态不符")

	# 回收队列在下一帧轮询时处理，实例对象回到对象池。
	await tree.process_frame
	if not first.recycled:
		_failures.append("实体回收未生效")

	var second := await component.show_entity_async(2, TEST_ENTITY_SCENE, TEST_ENTITY_GROUP) as SliceTestEntity
	if second == null or second != first or second.is_new_instance:
		_failures.append("对象池复用实体失败")

	var third := await component.show_entity_async(3, TEST_ENTITY_SCENE, TEST_ENTITY_GROUP) as SliceTestEntity
	if third == null or third == first:
		_failures.append("显示第二个实体失败")

	component.attach_entity(3, 2)
	if component.get_parent_entity(3) != second or component.get_child_entity_count(2) != 1 or component.get_child_entity(2) != third:
		_failures.append("附加实体关系不符")
	if third.get_parent() != second:
		_failures.append("附加实体未移动节点")

	component.detach_entity(3)
	if component.get_parent_entity(3) != null or component.get_child_entity_count(2) != 0:
		_failures.append("解除实体关系不符")
	if third.get_parent() != group.helper:
		_failures.append("解除实体后节点未回到实体组")

	component.hide_all_loaded_entities()
	if component.entity_count != 0:
		_failures.append("隐藏全部实体后仍有残留")

	# 事件延迟到下一帧分发，等几帧再统计次数。
	for i in 3:
		await tree.process_frame

	if _entity_success != 3 or _entity_failure != 1 or _entity_hide != 3:
		_failures.append("实体事件次数不符：%d/%d/%d" % [_entity_success, _entity_failure, _entity_hide])

	_remove_file(TEST_ENTITY_SCENE)


func _check_ui() -> void:
	var component := GF.ui()
	if component == null:
		_failures.append("界面组件未注册")
		return

	_write_text_file(TEST_UI_FORM, "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://TheGame/MainPack/Scripts/UI/slice_test_ui_form.gd\" id=\"1_f\"]\n\n[node name=\"SliceTestUIForm\" type=\"Control\"]\nscript = ExtResource(\"1_f\")\n")

	if not component.add_ui_group(TEST_UI_GROUP, TEST_UI_GROUP_DEPTH):
		_failures.append("添加界面组失败")
		return

	if component.add_ui_group(TEST_UI_GROUP, TEST_UI_GROUP_DEPTH):
		_failures.append("重复添加界面组应被拒绝")

	GF.event().subscribe(OpenUIFormSuccessEventArgs.ID, _on_ui_success)
	GF.event().subscribe(OpenUIFormFailureEventArgs.ID, _on_ui_failure)
	GF.event().subscribe(CloseUIFormCompleteEventArgs.ID, _on_ui_close)

	var tree := Engine.get_main_loop() as SceneTree
	var group := component.get_ui_group(TEST_UI_GROUP)
	if group == null or group.ui_form_count != 0 or group.depth != TEST_UI_GROUP_DEPTH:
		_failures.append("界面组初始状态不符")

	# 资源不存在时失败回调同步触发，等待器必须立即完结而不是挂起。
	var missing: Variant = await component.open_ui_form_async("res://nope.tscn", TEST_UI_GROUP)
	if missing != null:
		_failures.append("打开不存在的界面应失败")

	var first := await component.open_ui_form_async(TEST_UI_FORM, TEST_UI_GROUP, 0, false, "user") as SliceTestUIForm
	if first == null:
		_failures.append("打开界面失败")
		return

	if first.ui_form_asset_name != TEST_UI_FORM or not first.is_new_instance or not first.is_opened:
		_failures.append("界面初始化不符")
	if first.user_data != "user" or first.ui_group != group or first.get_parent() != group.helper:
		_failures.append("界面初始化参数不符")
	if first.ui_group_depth != TEST_UI_GROUP_DEPTH or first.depth_in_ui_group != 1 or first.is_paused or first.is_covered:
		_failures.append("首个界面的层级与遮挡状态不符：%d/%d" % [first.ui_group_depth, first.depth_in_ui_group])
	if not component.has_ui_form(first.serial_id) or component.get_ui_form(first.serial_id) != first or not component.is_valid_ui_form(first):
		_failures.append("界面查询不符")
	if component.get_ui_form_by_asset_name(TEST_UI_FORM) != first or component.get_ui_forms(TEST_UI_FORM).size() != 1:
		_failures.append("按资源名查询界面不符")

	await tree.process_frame
	if first.update_count == 0:
		_failures.append("界面轮询未生效")

	var second := await component.open_ui_form_async(TEST_UI_FORM, TEST_UI_GROUP, 0, true) as SliceTestUIForm
	if second == null or second == first:
		_failures.append("打开第二个界面失败")
		return

	if group.ui_form_count != 2 or group.current_ui_form != second:
		_failures.append("界面组内界面顺序不符")
	if second.depth_in_ui_group != 2 or first.depth_in_ui_group != 1:
		_failures.append("界面层级刷新不符：%d/%d" % [first.depth_in_ui_group, second.depth_in_ui_group])
	if not first.is_paused or not first.is_covered:
		_failures.append("被遮挡界面未暂停")

	component.close_ui_form(second.serial_id)
	if component.has_ui_form(second.serial_id) or not second.is_closed:
		_failures.append("关闭界面后状态不符")
	if first.is_paused or first.is_covered or first.depth_in_ui_group != 1:
		_failures.append("关闭顶层界面后下层界面未恢复")

	# 回收队列在下一帧轮询时处理，实例对象回到对象池。
	await tree.process_frame
	if not second.recycled:
		_failures.append("界面回收未生效")

	var reopened := await component.open_ui_form_async(TEST_UI_FORM, TEST_UI_GROUP) as SliceTestUIForm
	if reopened == null or reopened != second or reopened.is_new_instance:
		_failures.append("对象池复用界面失败")

	component.refocus_ui_form(first.serial_id)
	if group.current_ui_form != first or first.refocus_count != 1:
		_failures.append("重新聚焦界面失败")
	if first.depth_in_ui_group != 2 or reopened.depth_in_ui_group != 1 or not reopened.is_covered:
		_failures.append("重新聚焦后层级不符")

	component.close_all_loaded_ui_forms()
	if group.ui_form_count != 0 or not component.get_all_loaded_ui_forms().is_empty():
		_failures.append("关闭全部界面后仍有残留")

	# 事件延迟到下一帧分发，等几帧再统计次数。
	for i in 3:
		await tree.process_frame

	if _ui_success != 3 or _ui_failure != 1 or _ui_close != 3:
		_failures.append("界面事件次数不符：%d/%d/%d" % [_ui_success, _ui_failure, _ui_close])

	_remove_file(TEST_UI_FORM)


func _check_sound() -> void:
	var component := GF.sound()
	if component == null:
		_failures.append("声音组件未注册")
		return

	if not component.add_sound_group(TEST_SOUND_GROUP, 2):
		_failures.append("添加声音组失败")
		return

	if component.add_sound_group(TEST_SOUND_GROUP, 2):
		_failures.append("重复添加声音组应被拒绝")

	if component.add_sound_group("SliceTestEmpty", 0):
		_failures.append("代理数量为 0 的声音组应被拒绝")

	GF.event().subscribe(PlaySoundSuccessEventArgs.ID, _on_sound_success)
	GF.event().subscribe(PlaySoundFailureEventArgs.ID, _on_sound_failure)

	var tree := Engine.get_main_loop() as SceneTree
	var group := component.get_sound_group(TEST_SOUND_GROUP)
	if group == null or group.sound_agent_count != 2 or component.sound_group_count == 0:
		_failures.append("声音组初始状态不符")

	# 声音组不存在时同步发出失败事件，仍然返回有效的序列编号。
	if component.play_sound(TEST_SOUND_ASSET, "SliceTestMissing") == SoundManager.INVALID_SERIAL_ID:
		_failures.append("播放声音不应返回无效序列编号")

	var serial_id := component.play_sound(TEST_SOUND_ASSET, TEST_SOUND_GROUP)
	if serial_id == SoundManager.INVALID_SERIAL_ID:
		_failures.append("播放声音失败")
		return

	# 资源异步加载，事件延迟到下一帧分发，等几帧再检查。
	for i in 5:
		await tree.process_frame

	var agent: Variant = _last_sound_agent
	if agent == null:
		_failures.append("播放声音成功事件未触发")
		return

	if agent.serial_id != serial_id or agent.sound_group != group:
		_failures.append("声音代理归属不符")
	if agent.sound_asset == null or agent.length <= 0.0 or agent.volume != 1.0 or agent.mute:
		_failures.append("声音代理初始状态不符")

	component.set_sound_group_volume(TEST_SOUND_GROUP, 0.5)
	if agent.volume != 0.5:
		_failures.append("声音组音量未同步到声音代理")

	component.set_sound_group_mute(TEST_SOUND_GROUP, true)
	if not agent.mute:
		_failures.append("声音组静音未同步到声音代理")

	if not component.stop_sound(serial_id):
		_failures.append("停止声音失败")

	component.stop_all_loaded_sounds()
	component.stop_all_loading_sounds()

	for i in 3:
		await tree.process_frame

	if _sound_success != 1 or _sound_failure != 1:
		_failures.append("声音事件次数不符：%d/%d" % [_sound_success, _sound_failure])


func _check_debugger() -> void:
	var component := GF.debugger()
	if component == null:
		_failures.append("调试器组件未注册")
		return

	var manager := GameFrameworkEntry.find_module(DebuggerManager) as DebuggerManager
	if manager == null:
		_failures.append("调试器模块未注册")
		return

	var root := manager.debugger_window_root
	if root == null or root.debugger_window_count == 0:
		_failures.append("默认调试器窗口未注册")
		return

	# 绘制上下文：按钮注册回调，链接点击路由回回调。
	var draw := DebuggerDraw.new()
	var clicked := [0]
	draw.button("Test", func() -> void: clicked[0] += 1)
	if not draw.get_text().contains("[url=a0]"):
		_failures.append("调试器按钮未生成链接")
	if not draw.handle_meta("a0") or clicked[0] != 1:
		_failures.append("调试器链接点击未路由到回调")
	if draw.handle_meta("a1"):
		_failures.append("未注册的调试器链接不应被处理")
	if DebuggerDraw.esc("[b]") != "[lb]b]":
		_failures.append("BBCode 转义不符")

	# 分级路径注册：自动创建窗口组。
	var window := SliceTestDebuggerWindow.new()
	component.register_debugger_window("SliceTest/Window", window)
	if window.initialize_count != 1 or window.component != component:
		_failures.append("调试器窗口初始化参数不符")
	if component.get_debugger_window("SliceTest/Window") != window:
		_failures.append("调试器窗口查询不符")
	if not component.select_debugger_window("SliceTest/Window"):
		_failures.append("选中调试器窗口失败")
	if component.select_debugger_window("SliceTest/Missing"):
		_failures.append("选中不存在的调试器窗口应失败")

	var group := component.get_debugger_window("SliceTest")
	if group == null or root.selected_window != group:
		_failures.append("调试器窗口组不符")

	# 展开全窗口驱动选中窗口链的进入 / 轮询 / 绘制。
	component.active_window = true
	component.show_full_window = true
	if window.enter_count != 1:
		_failures.append("调试器窗口进入回调未触发")

	var tree := Engine.get_main_loop() as SceneTree
	for i in 60:
		await tree.process_frame
		if window.update_count > 0 and window.draw_count > 0:
			break

	if window.update_count == 0:
		_failures.append("调试器窗口轮询未生效")
	if window.draw_count == 0:
		_failures.append("调试器窗口绘制未生效")

	component.show_full_window = false
	if window.leave_count != 1:
		_failures.append("调试器窗口离开回调未触发")

	if not component.unregister_debugger_window("SliceTest/Window"):
		_failures.append("解除注册调试器窗口失败")
	if window.shutdown_count != 1 or component.get_debugger_window("SliceTest/Window") != null:
		_failures.append("调试器窗口解除注册后状态不符")

	# 控制台窗口串联框架日志辅助器，框架日志应同时进入控制台。
	# 日志行数达到上限时会挤出最旧的日志，先调大上限再比较数量。
	var console_window := component.console_window
	if console_window == null:
		_failures.append("控制台调试器窗口未注册")
	else:
		console_window.max_line = 1000
		var before: int = console_window.get_log_counts()["info"]
		GFLog.info("[SliceTest] 调试器日志捕获验证")
		var after: int = console_window.get_log_counts()["info"]
		if after != before + 1:
			_failures.append("控制台窗口未捕获框架日志：%d/%d" % [before, after])


func _read_file(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)


func _write_file(path: String, bytes: PackedByteArray) -> void:
	var directory := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory):
		DirAccess.make_dir_recursive_absolute(directory)

	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _write_text_file(path: String, text: String) -> void:
	var directory := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory):
		DirAccess.make_dir_recursive_absolute(directory)

	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _remove_archive_files(folder: String) -> void:
	var data_directory := "user://%s/Data" % folder
	var dir := DirAccess.open(data_directory)
	if dir != null:
		for file_name in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(data_directory)

	_remove_file("user://%s/Catalogue.sav" % folder)
	DirAccess.remove_absolute("user://%s" % folder)


func _make_task(serial_id: int, tag: String, priority: int) -> TaskBase:
	var task := TaskBase.new()
	task.initialize_task(serial_id, tag, priority, null)
	return task


func _report() -> void:
	if _failures.is_empty():
		GFLog.info("[SliceTest] 全部验证通过")
	else:
		for failure in _failures:
			GFLog.error("[SliceTest] 失败：%s" % failure)
