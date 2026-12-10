package;

import haxe.Json;
using StringTools;

typedef SwagSection = {
	sectionNotes:Array<Array<Dynamic>>, lengthInSteps:Int, mustHitSection:Bool,
	bpm:Float, changeBPM:Bool, altAnim:Bool, gfSection:Bool
}

typedef SwagSong = {
	song:String, notes:Array<SwagSection>, events:Array<Array<Dynamic>>, bpm:Float,
	needsVoices:Bool, speed:Float, player1:String, player2:String, gfVersion:String, stage:String
}

class Song
{
	public static function load(file:String, folder:String):SwagSong
	{
		var raw = Paths.getText('data/' + folder + '/' + file + '.json');
		if (raw == null) return null;
		raw = raw.trim();
		while (raw.length > 0 && !raw.endsWith('}')) raw = raw.substr(0, raw.length - 1);
		var j:Dynamic = Json.parse(raw);
		var s:Dynamic = Reflect.hasField(j, 'song') && !Std.isOfType(j.song, String) ? j.song : j;

		var song:SwagSong = {
			song: Paths.fld(s, 'song', folder),
			bpm: Paths.fld(s, 'bpm', 100),
			speed: Paths.fld(s, 'speed', 1),
			needsVoices: Paths.fld(s, 'needsVoices', true),
			player1: Paths.fld(s, 'player1', 'bf'),
			player2: Paths.fld(s, 'player2', 'dad'),
			gfVersion: Paths.fld(s, 'gfVersion', Paths.fld(s, 'player3', 'gf')),
			stage: Paths.fld(s, 'stage', 'stage'),
			events: Paths.fld(s, 'events', []),
			notes: []
		};
		var secs:Array<Dynamic> = Paths.fld(s, 'notes', []);
		for (sec in secs)
			song.notes.push({
				sectionNotes: Paths.fld(sec, 'sectionNotes', []),
				lengthInSteps: Paths.fld(sec, 'lengthInSteps', 16),
				mustHitSection: Paths.fld(sec, 'mustHitSection', true),
				bpm: Paths.fld(sec, 'bpm', song.bpm),
				changeBPM: Paths.fld(sec, 'changeBPM', false),
				altAnim: Paths.fld(sec, 'altAnim', false),
				gfSection: Paths.fld(sec, 'gfSection', false)
			});
		return song;
	}
}
