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
	static final lanes:Array<String> = ['note_left', 'note_down', 'note_up', 'note_right'];
	static final colors:Array<Int> = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];

	var buttons:Array<{id:String, area:Rectangle, color:Int}> = [];
	var touches:Map<Int, String> = [];
	var layout:String = '';
	var filled:Bool = false;

	public static function pressed(id:String):Bool
		return held.exists(id) && held.get(id) > 0;

	public static function justPressed(id:String):Bool
		return pressedNow.exists(id);

	public static function justReleased(id:String):Bool
		return releasedNow.exists(id);

	public static function init()
	{
		var controls = new TouchControls();
		Lib.current.stage.addChild(controls);
		openfl.ui.Multitouch.inputMode = openfl.ui.MultitouchInputMode.TOUCH_POINT;
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_BEGIN, (e:TouchEvent) -> controls.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_MOVE, (e:TouchEvent) -> if(controls.touches.exists(e.touchPointID)) controls.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_END, (e:TouchEvent) -> controls.end(e.touchPointID));
		FlxG.signals.preUpdate.add(controls.step);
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
		var play = PlayState.instance;
		var playing = FlxG.state == play && play != null && play.subState == null && !play.inCutscene;
		var next = !ClientPrefs.data.touchControls ? 'none' : (playing ? 'game' : 'menu');
		var key = '$next ${stage.stageWidth} ${stage.stageHeight} ${ClientPrefs.data.touchAlpha}';
		if(key != layout)
		{
			layout = key;
			build(next);
		}
	}

	function build(type:String)
	{
		for(id in [for(id in touches.keys()) id]) end(id);
		buttons = [];
		graphics.clear();
		var w:Float = stage.stageWidth;
		var h:Float = stage.stageHeight;
		var s = h * 0.13;
		function button(id:String, x:Float, y:Float, width:Float, height:Float, color:Int)
		{
			buttons.push({id: id, area: new Rectangle(x, y, width, height), color: color});
			graphics.lineStyle(3, color, ClientPrefs.data.touchAlpha);
			graphics.beginFill(color, ClientPrefs.data.touchAlpha * (type == 'game' && id != 'pause' ? 0.25 : 0.6));
			graphics.drawRoundRect(x, y, width, height, 24);
			graphics.endFill();
		}
		if(type == 'menu')
		{
			button('ui_left', s * 0.3, h - s * 2.2, s, s, colors[0]);
			button('ui_down', s * 1.35, h - s * 1.15, s, s, colors[1]);
			button('ui_up', s * 1.35, h - s * 3.25, s, s, colors[2]);
			button('ui_right', s * 2.4, h - s * 2.2, s, s, colors[3]);
			button('accept', w - s * 1.4, h - s * 1.5, s, s, colors[2]);
			button('back', w - s * 2.6, h - s * 1.5, s, s, colors[3]);
		}
		else if(type == 'game')
		{
			for(i => lane in lanes) button(lane, i * w / 4, h * 0.2, w / 4, h * 0.8, colors[i]);
			button('pause', w - s * 1.2, s * 0.2, s, s * 0.7, 0xFFFFFF);
		}
	}

	function touch(point:Int, x:Float, y:Float)
	{
		var found:String = null;
		for(button in buttons) if(button.area.contains(x, y)) found = button.id;
		if(touches.get(point) == found) return;
		end(point);
		if(found == null) return;
		touches.set(point, found);
		held.set(found, (held.exists(found) ? held.get(found) : 0) + 1);
		if(held.get(found) != 1) return;
		pending.set(found, true);
		lane(found, true);
	}

	function end(point:Int)
	{
		var id = touches.get(point);
		if(id == null) return;
		touches.remove(point);
		held.set(id, held.get(id) - 1);
		if(held.get(id) > 0) return;
		pendingRelease.set(id, true);
		lane(id, false);
	}

	@:access(states.PlayState)
	function lane(id:String, down:Bool)
	{
		var index = lanes.indexOf(id);
		if(index < 0 || PlayState.instance == null || FlxG.state != PlayState.instance) return;
		if(down) PlayState.instance.keyPressed(index);
		else PlayState.instance.keyReleased(index);
	}
}
#end
