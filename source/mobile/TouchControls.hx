package mobile;

#if mobile
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.TouchEvent;
import openfl.geom.Rectangle;
import flixel.system.scaleModes.FillScaleMode;
import flixel.system.scaleModes.RatioScaleMode;
import states.PlayState;

class TouchControls extends Sprite
{
	static var held:Map<String, Int> = [];
	static var pending:Map<String, Bool> = [];
	static var pendingRelease:Map<String, Bool> = [];
	static var pressedNow:Map<String, Bool> = [];
	static var releasedNow:Map<String, Bool> = [];

	var buttons:Array<{id:String, area:Rectangle}> = [];
	var touches:Map<Int, String> = [];
	var layout:String = '';
	var filled:Bool = false;

	public static function pressed(id:String):Bool
		return held.exists(id) && held.get(id) > 0;

	public static function justPressed(id:String):Bool
		return pressedNow.exists(id);

	public static function justReleased(id:String):Bool
		return releasedNow.exists(id);

	public static function press(id:String):Bool
	{
		held.set(id, (held.exists(id) ? held.get(id) : 0) + 1);
		if(held.get(id) != 1) return false;
		pending.set(id, true);
		return true;
	}

	public static function release(id:String):Bool
	{
		if(!pressed(id)) return false;
		held.set(id, held.get(id) - 1);
		if(held.get(id) > 0) return false;
		pendingRelease.set(id, true);
		return true;
	}

	public static function playing():Bool
	{
		var play = PlayState.instance;
		return play != null && FlxG.state == play && play.subState == null && !play.inCutscene;
	}

	public static function init()
	{
		var controls = new TouchControls();
		Lib.current.stage.addChild(controls);
		openfl.ui.Multitouch.inputMode = openfl.ui.MultitouchInputMode.TOUCH_POINT;
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_BEGIN, (e:TouchEvent) -> controls.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_MOVE, (e:TouchEvent) -> if(controls.touches.exists(e.touchPointID)) controls.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_END, (e:TouchEvent) -> controls.end(e.touchPointID));
		FlxG.signals.preUpdate.add(controls.step);
		Hitbox.init();
	}

	function new()
	{
		super();
	}

	function step()
	{
		pressedNow = pending;
		releasedNow = pendingRelease;
		pending = [];
		pendingRelease = [];
		if(filled != ClientPrefs.data.fillScreen)
		{
			filled = ClientPrefs.data.fillScreen;
			FlxG.scaleMode = filled ? new FillScaleMode() : new RatioScaleMode();
		}
		var show = ClientPrefs.data.touchControls && !playing();
		var key = '$show ${stage.stageWidth} ${stage.stageHeight} ${ClientPrefs.data.touchAlpha} ${ClientPrefs.data.touchScale}';
		if(key != layout)
		{
			layout = key;
			build(show);
		}
	}

	function build(show:Bool)
	{
		for(point in [for(point in touches.keys()) point]) end(point);
		buttons = [];
		graphics.clear();
		if(!show) return;
		var w:Float = stage.stageWidth;
		var h:Float = stage.stageHeight;
		var s = h * 0.13 * ClientPrefs.data.touchScale;
		function button(id:String, x:Float, y:Float, color:Int)
		{
			buttons.push({id: id, area: new Rectangle(x, y, s, s)});
			graphics.lineStyle(3, color, ClientPrefs.data.touchAlpha);
			graphics.beginFill(color, ClientPrefs.data.touchAlpha * 0.6);
			graphics.drawRoundRect(x, y, s, s, 24);
			graphics.endFill();
		}
		button('ui_left', s * 0.3, h - s * 2.2, 0xC24B99);
		button('ui_down', s * 1.35, h - s * 1.15, 0x00FFFF);
		button('ui_up', s * 1.35, h - s * 3.25, 0x12FA05);
		button('ui_right', s * 2.4, h - s * 2.2, 0xF9393F);
		button('accept', w - s * 1.4, h - s * 1.5, 0x12FA05);
		button('back', w - s * 2.6, h - s * 1.5, 0xF9393F);
	}

	function touch(point:Int, x:Float, y:Float)
	{
		var found:String = null;
		for(button in buttons) if(button.area.contains(x, y)) found = button.id;
		if(touches.get(point) == found) return;
		end(point);
		if(found == null) return;
		touches.set(point, found);
		press(found);
	}

	function end(point:Int)
	{
		var id = touches.get(point);
		if(id == null) return;
		touches.remove(point);
		release(id);
	}
}
#end
