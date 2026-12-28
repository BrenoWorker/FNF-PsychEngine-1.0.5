package options;

#if mobile
import mobile.Hitbox;
import options.Option.OptionType;

class MobileOptionsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = Language.getPhrase('mobile_menu', 'Mobile Options');
		rpcTitle = 'Mobile Options Menu';
		addSetting('Hitbox', 'Shows the four note zones during songs.', 'hitboxEnabled', BOOL);
		addSetting('Hitbox Style', 'Look of the hitbox when no custom image is used.', 'hitboxStyle', STRING, ['Gradient', 'Solid', 'Outline', 'Invisible']);
		addSetting('Hitbox Image', 'PNG from mods/images/hitbox/. Use name.png or name_left, name_down, name_up, name_right.', 'hitboxImage', STRING, Hitbox.imageNames());
		addSetting('Hitbox Colors', 'Colors used by the default hitbox.', 'hitboxColor', STRING, ['Arrow Colors', 'White']);
		addSetting('Hitbox Position', 'Screen edge where the hitbox starts.', 'hitboxPosition', STRING, ['Bottom', 'Top']);
		range('Hitbox Height', 'Part of the screen covered by the hitbox.', 'hitboxSize', 0.2, 1);
		range('Hitbox Opacity', 'Opacity while not touched.', 'hitboxAlpha', 0, 1);
		range('Pressed Opacity', 'Opacity while touched.', 'hitboxPressAlpha', 0, 1);
		var vibration = new Option('Vibration', 'Vibration time in milliseconds when a zone is touched.', 'hitboxVibration', INT);
		vibration.minValue = 0;
		vibration.maxValue = 100;
		vibration.scrollSpeed = 30;
		vibration.displayFormat = '%vms';
		addOption(vibration);
		addSetting('Pause Button', 'Shows a pause button during songs.', 'hitboxPause', BOOL);
		addSetting('Virtual Pad', 'Shows the direction, accept and back buttons in menus.', 'touchControls', BOOL);
		range('Pad Opacity', 'Opacity of the menu buttons.', 'touchAlpha', 0.1, 1);
		range('Pad Size', 'Size of the menu buttons.', 'touchScale', 0.5, 1.5);
		addSetting('Fill Screen', 'Stretches the game to fill tablet screens.', 'fillScreen', BOOL);
		Hitbox.preview = true;
		super();
	}

	function addSetting(name:String, description:String, variable:String, type:OptionType, ?choices:Array<String>)
		addOption(new Option(name, description, variable, type, choices));

	function range(name:String, description:String, variable:String, min:Float, max:Float)
	{
		var option = new Option(name, description, variable, PERCENT);
		option.minValue = min;
		option.maxValue = max;
		addOption(option);
	}

	override function destroy()
	{
		Hitbox.preview = false;
		super.destroy();
	}
}
#end
