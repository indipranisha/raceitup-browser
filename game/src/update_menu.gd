extends Node
const Updater=preload("updater.gd")
const UI=preload("ui.gd")
var service=Updater.new()
var main
var ui
var dot
var progress
var amount

func setup(game):
	main=game
	ui=game.ui
	add_child(service)
	service.changed.connect(refresh)
	service.restart.connect(game.finish_shutdown)
	if not game.smoke and not OS.has_feature("web"): service.start.call_deferred()

func button():
	if OS.has_feature("web"): return
	var b=ui.button("Update",128,33,171,69,open,UI.NAVY,"update",23)
	b.tooltip_text="Check for a new version"
	dot=ui.panel(275,24,26,26,"#38ed82",13,3)
	dot.visible=not service.offer.is_empty()

func refresh():
	if main.page=="home" and is_instance_valid(dot): dot.visible=not service.offer.is_empty()
	if main.page=="updates": draw_menu()

func open():
	draw_menu()
	if service.state in ["idle","error","current"]: service.check()

func leave():
	if service.state in ["installing","restarting"]: return
	service.cancel()
	main.home()

func draw_menu():
	main.screen("updates",leave)
	var busy=service.state in ["installing","restarting"]
	ui.panel(0,0,1280,720,"#06172dde",0)
	ui.panel(235,120,810,473,UI.NAVY,30,2)
	ui.text("Game updates",250,158,780,65,42)
	ui.text("RaceItUp   •   "+service.current,259,228,762,44,22,"#a6d7fc")
	ui.text(service.message,245,299,790,56,24)
	if service.state=="available":
		ui.text("Download %d MB and restart? Your cars and scores stay saved."%ceili(service.offer.bytes/1000000.0),245,368,790,42,19,"#cceafe")
		ui.focus_first=ui.button("Not now",296,462,286,79,leave,UI.BLUE)
		ui.button("Update & restart",607,462,376,79,service.confirm.bind(main.profile),UI.GREEN)
	elif service.state=="downloading":
		ui.panel(354,391,512,17,"#243d59",8)
		progress=ui.panel(354,391,1,17,"#38ed82",8)
		amount=ui.text("0%",868,376,100,48,19)
		ui.button("Cancel",474,462,332,79,leave,UI.BLUE)
	elif service.state=="error":
		ui.button("Back",299,462,310,79,leave,UI.BLUE)
		ui.button("Try again",676,462,310,79,service.check,UI.TEAL)
	elif not busy:
		ui.button("Back",474,462,332,79,leave,UI.BLUE)

func _process(_dt):
	if main and main.page=="updates" and service.state=="downloading":
		var portion=clampf(float(service.http.get_downloaded_bytes())/service.offer.bytes,0.0,1.0)
		progress.size.x=maxf(1,512*portion)
		amount.text="%d%%"%floori(100*portion)
