package options;

#if MODS_ALLOWED
import backend.ModImporter;

class ModSupportSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = Language.getPhrase('mod_support_menu', 'Mod Support');
		rpcTitle = 'Mod Support Menu';
		addOption(new Option('Import V-Slice Mods', 'Converts V-Slice mods to the Psych format.', 'importVSlice', BOOL));
		addOption(new Option('Import Codename Mods', 'Converts Codename Engine mods to the Psych format.', 'importCodename', BOOL));
		addOption(new Option('Import Events', 'Converts supported chart events.', 'importEvents', BOOL));
		var reimport = new Option('Reimport Mods', 'Press to convert every mod again. Converted files are overwritten.', 'reimportMods', BOOL);
		reimport.onChange = () -> {
			ModImporter.run(true);
			ClientPrefs.data.reimportMods = false;
			FlxG.sound.play(Paths.sound('confirmMenu'));
		};
		addOption(reimport);
		super();
	}
}
#end
