package scripting;

#if LUA_ALLOWED
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxTimer;
import psychlua.LuaUtils;

class MenuLua
{
	public static var active:Array<MenuLua> = [];
	public var lua:State;
	public var callbacks:Map<String, Dynamic> = [];
	var state:ScriptedState;
	var objects:Map<String, Dynamic> = [];
	var tweens:Map<String, FlxTween> = [];
	var timers:Map<String, FlxTimer> = [];

	public function new(state:ScriptedState)
	{
		this.state = state;
		lua = LuaL.newstate();
		LuaL.openlibs(lua);
		active.push(this);
		register();
	}

	public function run(path:String):Bool
	{
		if(LuaL.dofile(lua, path) == Lua.LUA_OK) return true;
		trace('Lua error: ' + Lua.tostring(lua, -1));
		return false;
	}

	public function call(name:String, args:Array<Dynamic>)
	{
		if(lua == null) return;
		Lua.getglobal(lua, name);
		if(Lua.type(lua, -1) != Lua.LUA_TFUNCTION)
		{
			Lua.pop(lua, 1);
			return;
		}
		for(arg in args) Convert.toLua(lua, arg);
		if(Lua.pcall(lua, args.length, 0, 0) != Lua.LUA_OK)
		{
			trace('Lua error in $name: ' + Lua.tostring(lua, -1));
			Lua.pop(lua, 1);
		}
	}

	public function destroy()
	{
		for(tween in tweens) tween.cancel();
		for(timer in timers) timer.cancel();
		active.remove(this);
		Lua.close(lua);
		lua = null;
	}

	function add(name:String, func:Dynamic)
	{
		callbacks.set(name, func);
		Lua.add_callback_function(lua, name);
	}

	function get(path:String):Dynamic
	{
		var parts = path.split('.');
		var first = parts.shift();
		var value:Dynamic = objects.exists(first) ? objects.get(first) : Reflect.getProperty(state, first);
		for(part in parts)
		{
			if(value == null) return null;
			value = Reflect.getProperty(value, part);
		}
		return value;
	}

	function set(path:String, value:Dynamic)
	{
		var dot = path.lastIndexOf('.');
		var target:Dynamic = dot < 0 ? state : get(path.substr(0, dot));
		if(target != null) Reflect.setProperty(target, path.substr(dot + 1), value);
	}

	function sprite(tag:String):FlxSprite
		return cast get(tag);

	function store(tag:String, object:Dynamic)
	{
		var old:Dynamic = objects.get(tag);
		if(old != null)
		{
			state.remove(old, true);
			old.destroy();
		}
		objects.set(tag, object);
	}

	function register()
	{
		add('getProperty', (path:String) -> get(path));
		add('setProperty', (path:String, value:Dynamic) -> set(path, value));
		add('getPropertyFromClass', (cls:String, field:String) -> {
			var value:Dynamic = Type.resolveClass(cls);
			for(part in field.split('.')) value = Reflect.getProperty(value, part);
			return value;
		});
		add('setPropertyFromClass', (cls:String, field:String, value:Dynamic) -> {
			var parts = field.split('.');
			var last = parts.pop();
			var target:Dynamic = Type.resolveClass(cls);
			for(part in parts) target = Reflect.getProperty(target, part);
			Reflect.setProperty(target, last, value);
		});
		add('makeLuaSprite', (tag:String, ?image:String, ?x:Float, ?y:Float) -> {
			var spr = new FlxSprite(x ?? 0, y ?? 0);
			if(image != null && image.length > 0) spr.loadGraphic(Paths.image(image));
			spr.antialiasing = ClientPrefs.data.antialiasing;
			store(tag, spr);
		});
		add('makeAnimatedLuaSprite', (tag:String, image:String, ?x:Float, ?y:Float) -> {
			var spr = new FlxSprite(x ?? 0, y ?? 0);
			spr.frames = Paths.getAtlas(image);
			spr.antialiasing = ClientPrefs.data.antialiasing;
			store(tag, spr);
		});
		add('makeGraphic', (tag:String, width:Int, height:Int, color:String) -> {
			sprite(tag).makeGraphic(width, height, CoolUtil.colorFromString(color));
		});
		add('addAnimationByPrefix', (tag:String, name:String, prefix:String, ?fps:Int, ?loop:Bool) -> {
			var spr = sprite(tag);
			spr.animation.addByPrefix(name, prefix, fps ?? 24, loop ?? true);
			if(spr.animation.curAnim == null) spr.animation.play(name);
		});
		add('addAnimationByIndices', (tag:String, name:String, prefix:String, indices:Array<Int>, ?fps:Int, ?loop:Bool) -> {
			sprite(tag).animation.addByIndices(name, prefix, indices, '', fps ?? 24, loop ?? false);
		});
		add('playAnim', (tag:String, name:String, ?forced:Bool) -> {
			var spr = sprite(tag);
			spr.animation.play(name, forced ?? false);
			spr.centerOffsets();
		});
		add('addLuaSprite', (tag:String) -> { state.add(objects.get(tag)); });
		add('addLuaText', (tag:String) -> { state.add(objects.get(tag)); });
		add('removeLuaSprite', (tag:String) -> {
			store(tag, null);
			objects.remove(tag);
		});
		add('scaleObject', (tag:String, x:Float, y:Float) -> {
			sprite(tag).scale.set(x, y);
			sprite(tag).updateHitbox();
		});
		add('screenCenter', (tag:String, ?axis:String) -> {
			switch((axis ?? 'xy').toLowerCase())
			{
				case 'x': sprite(tag).screenCenter(X);
				case 'y': sprite(tag).screenCenter(Y);
				default: sprite(tag).screenCenter();
			}
		});
		add('makeLuaText', (tag:String, text:String, ?width:Int, ?x:Float, ?y:Float) -> {
			var label = new FlxText(x ?? 0, y ?? 0, width ?? 0, text, 16);
			label.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			store(tag, label);
		});
		add('makeAlphabet', (tag:String, text:String, ?x:Float, ?y:Float, ?bold:Bool) -> {
			var label = new Alphabet(x ?? 0, y ?? 0, text, bold ?? true);
			objects.set(tag, label);
		});
		add('setTextString', (tag:String, text:String) -> set(tag + '.text', text));
		add('setTextSize', (tag:String, size:Int) -> set(tag + '.size', size));
		add('setTextColor', (tag:String, color:String) -> set(tag + '.color', CoolUtil.colorFromString(color)));
		add('startTween', (tag:String, object:String, values:Dynamic, duration:Float, ?ease:String) -> {
			if(tweens.exists(tag)) tweens.get(tag).cancel();
			tweens.set(tag, FlxTween.tween(get(object), values, duration, {
				ease: LuaUtils.getTweenEaseByString(ease ?? 'linear'),
				onComplete: (_) -> call('onTweenCompleted', [tag])
			}));
		});
		add('cancelTween', (tag:String) -> { if(tweens.exists(tag)) tweens.get(tag).cancel(); });
		add('runTimer', (tag:String, time:Float, ?loops:Int) -> {
			if(timers.exists(tag)) timers.get(tag).cancel();
			timers.set(tag, new FlxTimer().start(time, (t) -> call('onTimerCompleted', [tag, t.loopsLeft]), loops ?? 1));
		});
		add('playSound', (name:String, ?volume:Float) -> { FlxG.sound.play(Paths.sound(name), volume ?? 1); });
		add('playMusic', (name:String, ?volume:Float, ?loop:Bool) -> { FlxG.sound.playMusic(Paths.music(name), volume ?? 1, loop ?? true); });
		add('setBpm', (bpm:Float) -> { Conductor.bpm = bpm; });
		add('flashCamera', (color:String, duration:Float) -> { FlxG.camera.flash(CoolUtil.colorFromString(color), duration); });
		add('shakeCamera', (intensity:Float, duration:Float) -> { FlxG.camera.shake(intensity, duration); });
		add('keyJustPressed', (name:String) -> Controls.instance.justPressed(name));
		add('keyPressed', (name:String) -> Controls.instance.pressed(name));
		add('keyReleased', (name:String) -> Controls.instance.justReleased(name));
		add('mouseClicked', () -> FlxG.mouse.justPressed);
		add('getMouseX', () -> FlxG.mouse.screenX);
		add('getMouseY', () -> FlxG.mouse.screenY);
		add('objectClicked', (tag:String) -> FlxG.mouse.justPressed && FlxG.mouse.overlaps(sprite(tag)));
		add('showCursor', (value:Bool) -> { FlxG.mouse.visible = value; });
		add('switchState', CustomStates.switchTo);
		add('resetState', () -> MusicBeatState.resetState());
		add('openOptions', CustomStates.openOptions);
		add('startSong', (song:String, ?difficulty:Int) -> CustomStates.startSong(song, difficulty ?? 1));
		add('loadWeek', (week:String, ?difficulty:Int) -> CustomStates.loadWeek(week, difficulty ?? 1));
		add('getWeeks', CustomStates.weeks);
		add('getSongs', CustomStates.songs);
		add('getModOption', (key:String) -> CustomStates.getOption(key));
		add('setModOption', (key:String, value:Dynamic) -> CustomStates.setOption(key, value));
		add('debugPrint', (text:Dynamic) -> trace(text));
	}
}
#end
