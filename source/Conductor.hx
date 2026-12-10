package;

import Song.SwagSong;

typedef BPMChange = {stepTime:Int, songTime:Float, bpm:Float}

class Conductor
{
	public static var bpm:Float = 100;
	public static var crochet:Float = 600;
	public static var stepCrochet:Float = 150;
	public static var songPosition:Float = 0;
	public static var offset:Float = 0;
	public static var safeZoneOffset:Float = 166.67; // 10 кадров как в Psych
	public static var bpmChanges:Array<BPMChange> = [];

	public static function changeBPM(v:Float):Void
	{
		bpm = v;
		crochet = 60000 / v;
		stepCrochet = crochet / 4;
	}

	public static function mapBPMChanges(s:SwagSong):Void
	{
		bpmChanges = [{stepTime: 0, songTime: 0, bpm: s.bpm}];
		var cur = s.bpm;
		var steps = 0;
		var pos = 0.0;
		for (sec in s.notes)
		{
			if (sec.changeBPM && sec.bpm != cur)
			{
				cur = sec.bpm;
				bpmChanges.push({stepTime: steps, songTime: pos, bpm: cur});
			}
			steps += sec.lengthInSteps;
			pos += 15000 / cur * sec.lengthInSteps;
		}
	}

	public static function lastChange(time:Float):BPMChange
	{
		var r = bpmChanges[0];
		for (c in bpmChanges) if (time >= c.songTime) r = c;
		return r;
	}
}
