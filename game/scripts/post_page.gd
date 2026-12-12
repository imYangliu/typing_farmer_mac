extends Control
## 邮局只展示进度。翻卡、换页、选目的地都不会结算奖励。
const Art = preload("res://scripts/village_art.gd")
const UI = preload("res://scripts/storybook_ui.gd")
const Cards = preload("res://scripts/post_art.gd")
const GREEN = Color("2f7054")
const BROWN = Color("57361e")
const MUTE = Color("805d3b")
const RED = Color("aa481f")
var hud
var farm: ValleyState
var post: ValleyPost
var tab := 0
var selection := 0
var tabs: Array[Button] = []
var routes: Array[Button] = []
var items: Array[Button] = []
var tasks: Array[Button] = []
var treats: Array[Button] = []
var visitor: TextureRect
var place: Button
var rain: Button
var balance: Label
var live_progress: Label
var message: Label
var content: VBoxContainer
var body: HBoxContainer
var plan_row: HBoxContainer
var display_state := ""

func setup(owner_hud, page: int = 0) -> void:
	hud = owner_hud
	farm = hud.state
	post = farm.post
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = hud.sheet(self, 1200, "阿麦的四季邮局", Art.AMAI, hud.close_modal, "回农场")
	var bar: HBoxContainer = hud.row(content)
	for i in 4:
		var b: Button = hud.button("", func(): switch(i))
		b.custom_minimum_size.x = 158
		tabs.append(b)
		bar.add_child(b)
	balance = hud.label("",19, MUTE)
	balance.size_flags_horizontal = SIZE_EXPAND_FILL
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(balance)
	if page == 0 and post.unread >= 0 and not post.delivered_today():
		# 昨天来不及读的信直接翻到原页，每封信也始终能在相册里找到。
		tab = 1
		selection = post.unread
		post.unread = -1
		build()
	else:
		switch(page)

func switch(index: int) -> void:
	tab = index
	selection = post.today_card()
	if tab == 1 and post.copies(selection) == 0:
		selection = -1
		for i in 24:
			if post.copies(i): selection = i
	if tab == 2: selection = maxi(0, post.placed)
	if tab == 3: selection = post.guest() if post.guest() >= 0 else post.route
	build()

func build() -> void:
	for control in [body,plan_row]:
		if is_instance_valid(control):
			control.hide()
			control.queue_free()
	plan_row = null
	live_progress = null
	place = null
	rain = null
	message = null
	tasks.clear()
	routes.clear()
	treats.clear()
	visitor = null
	items.clear()
	tabs[0].text = "今日邮路"
	tabs[1].text = "明信片册  %d/24" % post.collected()
	tabs[2].text = "庭院装扮"
	tabs[3].text = "朋友来做客" if post.guest() < 0 else ValleyPost.FRIENDS[post.guest()] + "来啦"
	for i in 4: hud.page_tab(tabs[i], i == tab)
	body = hud.row(content, 18)
	var left: PanelContainer = hud.paper(body, false, 15)
	left.custom_minimum_size = Vector2(523,490)
	var page: VBoxContainer = hud.stack(left, 8)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.paint.rule(body,true)
	var side: VBoxContainer = hud.stack(body,12)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	match tab:
		0:
			var revealed := post.delivered_today()
			var fresh := post.unread == post.today_card()
			if revealed: post.unread = -1
			card(page, post.today_card(), revealed, fresh)
			today(side)
		1:
			card(page, selection, selection >= 0 and post.copies(selection) > 0, false)
			album(side)
		2: yard(page, side)
		3: guests(page, side)
	display_state = signature()
	refresh()

func signature() -> String:
	return "%s/%d/%d/%d/%d/%d/%d" % [post.day, post.done_count(), post.route, post.tomorrow,post.owned,post.placed,post.treated]

func refresh() -> void:
	if display_state != signature():
		build()
		return
	balance.text = "已收信 %d 天     金叶 %d     %d 金币" % [post.total(),post.leaves,farm.coins]
	if is_instance_valid(live_progress):
		live_progress.text = "收获 %d/%d 块田  或  敲键 %d/%d 次" % [post.harvests,post.harvest_target(),post.keys,post.key_target()]
	if not treats.is_empty():
		var spare: Array = farm.surplus_quote().units
		for i in 3:
			var gain := mini(15 - post.bonds[selection],2 if ValleyPost.FAVORITES[selection] == i else 1)
			treats[i].text = "给 1 份%s   ·   好感 +%d       余粮 %d" % [ValleyState.CROPS[i].name,gain,spare[i]]
			treats[i].disabled = spare[i] == 0
	if is_instance_valid(place):
		place.disabled = post.placed == selection or not post.can_place(selection,farm.coins)
		rain.disabled = post.leaves < 2

func copy(parent: Control, value: String, points := 18, ink := MUTE) -> Label:
	var l: Label = hud.label(value,points,ink)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func card(parent: Control, id: int, open: bool, fresh: bool) -> void:
	if id < 0: id = post.today_card()
	var story: Array = Cards.STORIES[id]
	var header: HBoxContainer = hud.row(parent)
	header.add_child(Art.picture(hud.paint.ornaments[UI.SPRING+id/6],38,32))
	var route: Label = hud.label("%s    第 %d 封" % [ValleyPost.ROUTES[id/6],id%6+1],19,GREEN)
	route.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(route)
	var seal := "新来信" if fresh else ("已送达" if open else "待投递")
	if open and post.copies(id) > 1: seal = "金色邮戳  × %d" % (post.copies(id)-1)
	header.add_child(hud.label(seal,18,RED))
	if open or tab == 0:
		var photo := Art.picture(Cards.postcard(id),488,321)
		parent.add_child(photo)
		hud.paint.ornament(photo,UI.TAPE,Rect2(192,-52,106,106),6)
		if not open or fresh: sleeve(photo, fresh)
	else:
		hud.illustrated(parent, Art.LETTER, 242)
	parent.add_child(hud.heading(story[0],31,BROWN))
	var note := copy(parent, story[1] if open else "今天帮阿麦做一件事，就能拆开这封信。" if tab == 0 else "这封信还在路上。选择这条邮路，就能接着读。",18,BROWN)
	note.custom_minimum_size.y = 77
	if fresh:
		note.modulate.a = 0
		var reveal := note.create_tween()
		reveal.tween_interval(.31)
		reveal.tween_property(note,"modulate:a",1.0,.4)

func sleeve(photo: TextureRect, opening: bool) -> void:
	# 只遮住插画下沿。新信第一次打开时，爪印封套从图上滑落。
	# 只裁切封套，固定相片的纸胶带可以跨过上边缘。
	var edge := Control.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	edge.clip_contents = true
	var paper := Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_child(paper)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper.draw.connect(func():
		var w := paper.size.x
		var h := paper.size.y
		var a := Vector2(0,h-116)
		var b := Vector2(w,h-116)
		var c := Vector2(w*.5,h-56)
		var d := Vector2(0,h)
		var e := Vector2(w,h)
		var grain := PackedVector2Array([Vector2(.18,.40),Vector2(.18,.66),Vector2(.82,.66),Vector2(.82,.40),Vector2(.5,.53)])
		paper.draw_colored_polygon(PackedVector2Array([a,d,e,b,c]),Color("f7cf96"),grain,UI.BOOK)
		paper.draw_colored_polygon(PackedVector2Array([d,c,e]),Color("ffeabb"),PackedVector2Array([grain[1],grain[4],grain[2]]),UI.BOOK)
		paper.draw_polyline(PackedVector2Array([a,c,b]),Color("97562d"),3,true)
		paper.draw_polyline(PackedVector2Array([d,c,e]),Color("ce8b47"),2,true)
		paper.draw_texture_rect(hud.paint.ornaments[UI.SEAL],Rect2(c-Vector2.ONE*47,Vector2.ONE*94),false)
	)
	if opening:
		var slide := paper.create_tween()
		slide.tween_property(paper,"position:y",-9.0,.13)
		slide.tween_property(paper,"position:y",135.0,.51).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		slide.tween_callback(edge.queue_free)

func job(panel: Control, icon: Texture2D, title: String, text_: String, done: bool, action_text: String, action: Callable) -> Label:
	var h: HBoxContainer = hud.row(hud.paper(panel,false,9),10)
	h.add_child(Art.picture(icon,76,76))
	var v: VBoxContainer = hud.stack(h, 5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	var line: HBoxContainer = hud.row(v,5)
	line.add_child(hud.label(title,21,GREEN if done else BROWN))
	if done:
		line.add_child(Art.picture(hud.paint.ornaments[UI.CHECK],31,27))
		line.add_child(hud.label("已完成",16,GREEN))
	var info := copy(v,text_,17)
	var b: Button = hud.button(action_text, action, not done)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = 102
	h.add_child(b)
	tasks.append(b)
	return info

func today(side: VBoxContainer) -> void:
	var sent := post.delivered_today()
	side.add_child(hud.heading("今天已收信    %d/3" % post.done_count() if sent else "任选一件，收下今天的信",31,GREEN))
	var next := post.next_card()
	var hint := "每件事各得 1 片金叶，可以做摆件或给农田下一场雨。"
	if sent:
		var remaining := 3-post.done_count()
		hint = "明日《%s》  ·  " % Cards.STORIES[next][0]
		hint += "今天还有 %d 片金叶可拿。" % remaining if remaining else "今天的金叶都拿到了！"
	copy(side,hint,17)
	live_progress = job(side,Art.texture(Art.FIELD),"照料农田","",post.farm_done(),"回农田",hud.close_modal)
	hud.paint.rule(side)
	var best := "今日最快 %.2f 秒" % (post.best_ms / 1000.0) if post.best_ms > 0 else "跟着亮起的字母，弹出 12 个音"
	job(side,hud.paint.ornaments[UI.BELL],"风铃小径",best,post.best_ms>0,"再弹" if post.best_ms else "弹风铃",func(): hud.action.emit("bells",0))
	hud.paint.rule(side)
	var location: String = FishingState.SPOTS[post.spot()] + (" · 夜晚" if post.night() else " · 白天")
	job(side,Art.texture(Art.ROD),"溪边采风","%s，钓 1 条鱼" % location,post.catch_done,"续钓" if farm.fishing.busy() else "去钓鱼",func(): hud.action.emit("post_fish",0))
	var count := post.visits[post.route]
	var info := "收齐一站的 6 封信，故事里的朋友会来农场做客。"
	if sent and count in ValleyPost.UNLOCK:
		var id := post.route * 3 + ValleyPost.UNLOCK.find(count)
		info = ("收到礼物「%s」，去庭院看看。" if count == 1 else "庭院新图样「%s」已解锁。") % ValleyPost.GIFTS[id]
		if count == 6: info = "解锁「%s」，%s也愿意来做客了！" % [ValleyPost.GIFTS[id],ValleyPost.FRIENDS[post.route]]
	elif post.collected() == 24: info = "四季相册已集齐。每次重游，明信片上都会多一枚金色邮戳。"
	elif sent: info = "明天再来会有新信。现在可以去庭院布置农场。"
	copy(side, info, 17, GREEN)
	plan_row = hud.row(content,10)
	plan_row.alignment = BoxContainer.ALIGNMENT_CENTER
	plan_row.add_child(hud.label("明天去哪里" if sent else "今天去哪里",18,BROWN))
	for index in 4:
		var n := mini(6, post.visits[index])
		var b: Button = hud.button("%s  %d/6" % [ValleyPost.ROUTES[index],n],func(): hud.action.emit("post_route",index),post.tomorrow == index)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		hud.button_icon(b,hud.paint.ornaments[UI.SPRING+index],32)
		b.disabled = not post.available(index)
		plan_row.add_child(b)
		routes.append(b)

func album(side: VBoxContainer) -> void:
	var id := selection if selection >= 0 else post.today_card()
	var region := id / 6
	var row: HBoxContainer = hud.row(side,7)
	for i in 4:
		var b: Button = hud.button(ValleyPost.ROUTES[i],func():
			selection = i*6 + clampi(post.visits[i]-1,0,5)
			build(), region == i)
		hud.page_tab(b,region == i)
		row.add_child(b)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		routes.append(b)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",11)
	side.add_child(grid)
	for i in 6:
		var index := region*6+i
		var known := post.copies(index) > 0
		var b: Button = hud.button("",func(): selection = index; build(),index==id)
		b.custom_minimum_size = Vector2(176,149)
		hud.paint.sample(b,index == id)
		grid.add_child(b)
		items.append(b)
		var image := Art.picture(Cards.postcard(index) if known else Art.texture(Art.LETTER),148,96)
		image.position = Vector2(14,10)
		if not known: image.modulate.a = .5
		b.add_child(image)
		var desc: Label = hud.label(Cards.STORIES[index][0] if known else "第 %d 封" % (i+1),16,GREEN if id==index else BROWN)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.position = Vector2(0,112)
		desc.size.x = 176
		b.add_child(desc)
	copy(side, "集齐 24 张后可以重游。再收到的卡会加盖金色邮戳。",17)
	var plan: Button = hud.button("设为明天的邮路" if post.delivered_today() else "今天去这里", func():
		hud.action.emit("post_route",region)
		switch(0),true)
	plan.disabled = not post.available(region)
	if plan.disabled: plan.text = "这一站的信已收齐"
	side.add_child(plan)

func yard(left: VBoxContainer, side: VBoxContainer) -> void:
	var id := selection
	var station := id / 3
	var tier := id % 3
	var name_: Label = hud.centered_label(left,ValleyPost.ROUTES[station] + "   ·   " + ValleyPost.GIFTS[id],32,GREEN)
	name_.add_theme_font_override("font",UI.BRUSH)
	left.add_child(Art.picture(Cards.gift(id),268,257))
	var info := "收下%s第 %d 封信后解锁" % [ValleyPost.ROUTES[station],ValleyPost.UNLOCK[tier]]
	var caption := "还需 %d 封信" % maxi(0,ValleyPost.UNLOCK[tier]-post.visits[station])
	if post.has_gift(id):
		info = ["春风吹落花瓣","萤火在草丛中闪烁","枫叶落在田边","雪花飘过庭院"][station]
		caption = "已摆在农场" if post.placed == id else "摆在农场"
	elif post.unlocked(id):
		info = "需要 %d 片金叶和 %d 金币" % [ValleyPost.COST[tier],ValleyPost.PRICE[tier]]
		caption = "制作并摆放"
	hud.centered_label(left,info,18,BROWN)
	place = hud.button(caption,func(): hud.action.emit("post_place",id),true)
	left.add_child(place)
	message = hud.centered_label(left, "做好的摆件可以随时免费更换。",16,MUTE)
	side.add_child(hud.label("每条邮路的第 1、3、6 封信解锁新摆件",19,GREEN))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	side.add_child(grid)
	for i in 12:
		var b: Button = hud.button("",func(): selection = i; build(),selection == i)
		b.custom_minimum_size = Vector2(128,110)
		hud.paint.sample(b,selection == i)
		grid.add_child(b)
		items.append(b)
		var icon := Art.picture(Cards.gift(i),106,91)
		icon.position = Vector2(11,8)
		if not post.unlocked(i): icon.modulate.a = .44
		b.add_child(icon)
		if post.has_gift(i):
			var mark: Label = hud.label("在用" if post.placed == i else "已有",14,GREEN)
			mark.position = Vector2(6,85)
			b.add_child(mark)
	rain = hud.button("用 2 片金叶唤雨   ·   全田生长 +35%",func(): hud.action.emit("post_rain",0))
	side.add_child(rain)

func guests(left: VBoxContainer, side: VBoxContainer) -> void:
	var id := selection
	var host := post.guest() == id
	var known := post.visits[id] >= ValleyPost.CARDS
	var full: bool = post.bonds[id] >= ValleyPost.LEVELS.back()
	var friend: String = ValleyPost.FRIENDS[id]
	var food: String = ValleyState.CROPS[ValleyPost.FAVORITES[id]].name
	var greeting: Label = hud.centered_label(left, "%s的%s" % [ValleyPost.ROUTES[id],friend],32,GREEN)
	greeting.add_theme_font_override("font",UI.BRUSH)
	visitor = Art.picture(Cards.friend_picture(id,0),242,234)
	left.add_child(visitor)
	if not known: visitor.modulate.a = .62
	var desc := "再收 %d 封%s的信，%s就会来做客。" % [6-post.visits[id],ValleyPost.ROUTES[id],friend]
	if known: desc = Cards.THANKS[id] if post.treated == id else Cards.GREETINGS[id]
	copy(left,desc,20,BROWN).custom_minimum_size.y = 68
	var level := "最好的朋友" if full else "最爱吃" + food
	hud.centered_label(left, "好感 %d / 15     ·     %s" % [post.bonds[id],level],20,RED)
	var row: HBoxContainer = hud.row(side,9)
	for i in 4:
		var b: Button = hud.button("",func(): selection = i; build(),id == i)
		b.custom_minimum_size = Vector2(128,127)
		hud.paint.sample(b,id == i)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
		items.append(b)
		var pic := Art.picture(Cards.friend_picture(i,0),99,84)
		pic.position = Vector2(15,6)
		if post.visits[i] < 6: pic.modulate.a = .52
		b.add_child(pic)
		var name_: Label = hud.label("今日来客" if i == post.guest() else ValleyPost.FRIENDS[i],17,GREEN if id==i else BROWN)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_.position = Vector2(0,92)
		name_.size.x = 128
		b.add_child(name_)
	var title := "今天轮到别的朋友做客了" if known else "收齐这条邮路，就能邀请新朋友"
	if host: title = ("吃饱啦，明天见！" if post.treated >= 0 else "老朋友来串门" if full else "请%s吃点什么？" % friend)
	side.add_child(hud.heading(title,30,GREEN))
	if host and post.treated < 0 and not full:
		for i in 3:
			var b: Button = hud.button("",func(): hud.action.emit("post_treat",i),i == ValleyPost.FAVORITES[id])
			treats.append(b)
			side.add_child(b)
		copy(side,"每天招待一次，只用余粮。委托和待磨粉的小麦都会留好。",16)
	else:
		copy(side,"朋友们会轮流来水渠旁边做客。喜欢的食物加 2 点好感，其他食物加 1 点。错过来访也不会降低好感。",18)
		if not known:
			var plan: Button = hud.button(("明天去" if post.delivered_today() else "今天去") + ValleyPost.ROUTES[id],func():
				hud.action.emit("post_route",id)
				switch(0),true)
			side.add_child(plan)
		elif not host:
			side.add_child(hud.button("看看今天的朋友",func(): switch(3),true))
	var bottom: VBoxContainer = hud.stack(hud.paper(side,true,9),4)
	bottom.add_child(hud.label("朋友帮忙    ·    农田生长速度  +%d%%" % post.friendship_bonus(),19,GREEN))
	copy(bottom,"每位朋友好感达到 3、8、15 时，全田永久加速 1%。",16)
	if host and post.treated == id and farm.elapsed - hud.board.guest_time < .2:
		var eat := visitor.create_tween()
		for phase in [[1,.61],[0,.11],[2,.92],[0,0.0]]:
			eat.tween_callback(visitor.set_texture.bind(Cards.friend_picture(id,phase[0])))
			eat.tween_interval(phase[1])
