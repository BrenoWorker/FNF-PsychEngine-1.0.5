package scripting;

import flixel.FlxState;
import backend.WeekData;
import backend.Difficulty;
import backend.Highscore;
import backend.Song;
import states.PlayState;
import states.LoadingState;

class CustomStates
{
	static final blocked:Array<String> = ['PlayState', 'LoadingState', 'ScriptedState', 'CopyState', 'FlashingState'];
	public static var bypass:Bool = false;
	public static var failed:Array<String> = [];

	public static function folders():Array<String>
	{
		var list:Array<String> = [];
		#if MODS_ALLOWED
		var mods:Array<String> = [];
		var top = Mods.parseList().enabled[0];
		if(top != null) mods.push(top);
		for(mod in Mods.pushGlobalMods()) if(!mods.contains(mod)) mods.push(mod);
		for(mod in mods) list.push(Paths.mods('$mod/custom_states/'));
		list.push(Paths.mods('custom_states/'));
		#end
		return list;
	}

	public static function scripts():Array<String>
	{
		var list:Array<String> = [];
		#if MODS_ALLOWED
		for(folder in folders())
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			var files = FileSystem.readDirectory(folder);
			files.sort(Reflect.compare);
			for(file in files)
			{
				var lower = file.toLowerCase();
				#if LUA_ALLOWED if(lower.endsWith('.lua')) list.push(folder + file); #end
				#if HSCRIPT_ALLOWED if(lower.endsWith('.hx')) list.push(folder + file); #end
			}
		}
		#end
		return list;
	}

	public static function fileName(path:String):String
	{
		var file = path.substr(path.lastIndexOf('/') + 1);
		return file.substr(0, file.lastIndexOf('.'));
	}

	public static function find(state:String):String
	{
		for(path in scripts())
			if(!failed.contains(path) && fileName(path).toLowerCase().indexOf(state.toLowerCase()) != -1) return path;
		return null;
	}

	public static function categories():Array<String>
		return [for(path in scripts()) if(fileName(path).endsWith('OptionsCategory')) path];

	public static function resolve(next:FlxState):FlxState
	{
		if(bypass)
		{
			bypass = false;
			return next;
		}
		var full = Type.getClassName(Type.getClass(next));
		var name = full.substr(full.lastIndexOf('.') + 1);
		if(blocked.contains(name) || full.indexOf('.editors.') != -1) return next;
		var path = find(name);
		return path == null ? next : new ScriptedState(name, path);
	}

	public static function create(name:String):FlxState
	{
		for(pack in ['states.', 'options.'])
		{
			var cls = Type.resolveClass(pack + name);
			if(cls != null) return Type.createInstance(cls, []);
		}
		var path = find(name);
		return path == null ? null : new ScriptedState(name, path);
	}

	public static function switchTo(name:String)
	{
		var next = create(name);
		if(next != null) MusicBeatState.switchState(next);
		else trace('Unknown state: $name');
	}

	public static function weeks():Array<String>
	{
		WeekData.reloadWeekFiles(false);
		return WeekData.weeksList.copy();
	}

	public static function songs():Array<String>
	{
		var list:Array<String> = [];
		for(name in weeks())
			for(song in WeekData.weeksLoaded.get(name).songs) list.push(song[0]);
		return list;
	}

	static function prepareWeek(index:Int)
	{
		var week = WeekData.weeksLoaded.get(WeekData.weeksList[index]);
		PlayState.storyWeek = index;
		WeekData.setDirectoryFromWeek(week);
		Difficulty.loadFromWeek(week);
	}

	static function load(song:String, difficulty:Int)
	{
		var path = Paths.formatToSongPath(song);
		PlayState.storyDifficulty = difficulty;
		Song.loadFromJson(Highscore.formatSong(path, difficulty), path);
		LoadingState.prepareToSong();
		LoadingState.loadAndSwitchState(new PlayState());
		if(FlxG.sound.music != null) FlxG.sound.music.volume = 0;
	}

	public static function startSong(song:String, difficulty:Int = 1)
	{
		var list = weeks();
		for(i => name in list)
			for(entry in WeekData.weeksLoaded.get(name).songs)
				if(Paths.formatToSongPath(entry[0]) == Paths.formatToSongPath(song))
				{
					prepareWeek(i);
					PlayState.isStoryMode = false;
					try load(entry[0], difficulty) catch(e:Dynamic) trace('Could not load $song: $e');
					return;
				}
		trace('Song not found: $song');
	}

	public static function loadWeek(name:String, difficulty:Int = 1)
	{
		var index = weeks().indexOf(name);
		if(index < 0) return;
		prepareWeek(index);
		PlayState.storyPlaylist = [for(song in WeekData.weeksLoaded.get(name).songs) song[0]];
		PlayState.isStoryMode = true;
		PlayState.campaignScore = 0;
		PlayState.campaignMisses = 0;
		try load(PlayState.storyPlaylist[0], difficulty) catch(e:Dynamic) trace('Could not load week $name: $e');
	}

	public static function getOption(key:String, ?mod:String):Dynamic
	{
		var data:Dynamic = FlxG.save.data.modOptions;
		return data == null ? null : Reflect.field(data, (mod ?? Mods.currentModDirectory) + ':' + key);
	}

	public static function setOption(key:String, value:Dynamic, ?mod:String)
	{
		if(FlxG.save.data.modOptions == null) FlxG.save.data.modOptions = {};
		Reflect.setField(FlxG.save.data.modOptions, (mod ?? Mods.currentModDirectory) + ':' + key, value);
		FlxG.save.flush();
	}

	public static function openOptions(name:String)
	{
		var subs:Map<String, Void->flixel.FlxSubState> = [
			'Note Colors' => () -> new options.NotesColorSubState(),
			'Controls' => () -> new options.ControlsSubState(),
			'Graphics' => () -> new options.GraphicsSettingsSubState(),
			'Visuals' => () -> new options.VisualsSettingsSubState(),
			'Gameplay' => () -> new options.GameplaySettingsSubState(),
			'Language' => () -> new options.LanguageSubState()
		];
		#if mobile subs.set('Mobile', () -> new options.MobileOptionsSubState()); #end
		if(subs.exists(name)) FlxG.state.openSubState(subs.get(name)());
		else
			for(path in categories())
				if(fileName(path) == name || fileName(path) == name + 'OptionsCategory')
					FlxG.state.openSubState(new ScriptedOptionsSubState(path));
	}
}
