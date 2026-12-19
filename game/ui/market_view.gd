extends "res://ui/workshop.gd"
const Market = preload("res://core/market.gd")
var page := 0
var quote := {}
var utc := 0
var clock_test := 0

func update_market_time():
	var time := clock_test if clock_test>0 else int(Time.get_unix_time_from_system())
	if time==utc:
		return
	utc = time
	if Market.day(time)>profile.p.day or not profile.p.mine:
		Market.refresh(profile,time)

func market_menu(cy: float):
	var y := cy-565
	panel(Rect2(25,y,670,1130),NIGHT,GOLD,32,3)
	label("星港集市",205,y+66,40,GOLD)
	icon(0,466,y+64,49)
	label(str(profile.p.gold),566,y+64,30,GOLD,126)
	for i in range(3):
		button("stall"+str(i),Rect2(55+206*i,y+121,198,77),["今日商店","补给背包","成就"][i],"gold" if page==i else "dark",26)
	match page:
		0:
			for i in range(6):
				product(i,y+270+i*117)
			label("距离补货   "+Market.countdown(utc)+"    ·    仅使用游戏金币",360,y+967,23,TEAL,595)
		1:
			for i in range(3):
				var data = Market.RATIONS[i]
				var at := y+309+i*157
				panel(Rect2(56,at-71,608,142),Color("1c335b"),EDGE,22)
				icon(data[2],126,at,88)
				label(data[0]+"  ×%d"%profile.p.items[i],310,at-23,26,GOLD,269)
				label(data[1],310,at+24,22,CREAM,269)
				var active: bool = profile.p.equipped==i+1
				button("carry"+str(i),Rect2(467,at-42,174,88),"卸下" if active else "携带","mint" if active else ("blue" if profile.p.items[i]>0 else "off"),26)
			label("最多携带一份，仅在点击迎战时消耗",360,y+739,24,BLUE)
			panel(Rect2(56,y+809,608,169),Color("1b3650"),Color("5cb3bf"),24)
			icon(7,128,y+893,102)
			label("星矿收益",316,y+853,28,GOLD)
			label("每 10 分钟结算",316,y+899,21,CREAM)
			label("上限 8 小时",316,y+935,21,BLUE)
			var amount := Market.income(profile,utc)
			button("harvest",Rect2(451,y+847,192,92),"领取 %d"%amount,"gold" if amount else "dark",25)
		2:
			for i in range(6):
				var item = Market.MEDALS[i]
				var stat := Market.medal(profile,i)
				var at := y+270+i*117
				panel(Rect2(55,at-53,610,107),Color("1c3152"),EDGE,18)
				icon(item[5],110,at,79)
				label(item[0],298,at-23,26,CREAM,280)
				var txt := "全部完成" if stat.done else "%s  %d / %d"%[item[1],stat.value,stat.goal]
				label(txt,298,at+20,22,TEAL,294)
				button("claim"+str(i),Rect2(470,at-37,174,80),"完成" if stat.done else str(stat.reward),"gold" if stat.ready else "off",25,0)
			label("完成目标后点击金币领取，进度自动保存",360,y+966,23,TEAL,590)
	button("back",Rect2(80,y+1016,560,85),"返回主城","blue",28)
	if not quote.is_empty():
		veil()
		panel(Rect2(66,cy-264,588,528),NIGHT,GOLD,28,3)
		sprite(quote.group,quote.icon,Vector2(360,cy-155),143)
		label(quote.name,360,cy-39,38,GOLD,458)
		label(quote.detail,360,cy+25,27,CREAM,500)
		label("本次花费  %d    ·    今日剩余  %d"%( [quote.price,quote.left] ),360,cy+84,25,TEAL,493)
		button("cancel_buy",Rect2(102,cy+144,242,85),"取消","dark")
		button("buy",Rect2(377,cy+144,242,85),"领取" if quote.price==0 else "确认购买","gold",27)

func product(i: int, at: float):
	var data := Market.offer(profile,i)
	var avail: bool = data.left>0 and not data.full
	panel(Rect2(55,at-53,610,107),Color("182f50"),EDGE,18)
	sprite(data.group,data.icon,Vector2(113,at),83)
	label(data.name,263,at-21,25,GOLD,207)
	label(data.detail,297,at+22,22,BLUE,272)
	label("余 %d"%data.left,406,at-21,19,TEAL,68)
	var txt := str(data.price) if data.price else "免费"
	if not avail:
		txt = "已达上限" if data.full else "售罄"
	button("offer"+str(i),Rect2(463,at-39,185,83),txt,"gold" if avail else "off",24,0 if avail and data.price else -1)

func market_action(key: String):
	var msg := ""
	var idx := int(key.right(1))
	if key.begins_with("stall"):
		page=idx
	elif key.begins_with("offer"):
		var item := Market.offer(profile,idx)
		if item.full or item.left<=0:
			msg = "已达上限或今日已售罄"
		else:
			quote = item
	elif key=="buy":
		msg = Market.buy(profile,quote,utc)
		quote = {}
	elif key=="cancel_buy":
		quote = {}
	elif key.begins_with("carry"):
		msg = Market.carry(profile,idx)
	elif key.begins_with("claim"):
		msg = Market.claim(profile,idx)
	elif key=="harvest":
		msg = Market.harvest(profile,utc)
	if msg!="":
		if msg.begins_with("领取") or msg.begins_with("已"):
			audio.play("merge")
		notify_player(msg,h/2+402)
