package;

import flixel.FlxSprite;
import haxe.Json;

class Note extends FlxSprite
{
	public static inline var swagWidth:Float = 112; // 160 * 0.7
	public static var colArray:Array<String> = ['purple', 'blue', 'green', 'red'];
	public static var fallbackColors:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	public var strumTime:Float = 0;
	public var noteData:Int = 0;
	public var mustPress:Bool = false;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;
	public var wasGoodHit:Bool = false;
	public var hitByOpponent:Bool = false;
	public var ignoreNote:Bool = false;
	public var prevNote:Note;
	public var isSustainNote:Bool = false;
	public var isEnd:Bool = false;
	public var sustainLength:Float = 0;
	public var noteType:String = '';
	public var noAnimation:Bool = false;
	public var hitCausesMiss:Bool = false;
	public var gfNote:Bool = false;
	public var animSuffix:String = '';
	public var hitHealth:Float = 0.023;
	public var missHealth:Float = 0.0475;
	public var earlyHitMult:Float = 0.5;
	public var lateHitMult:Float = 1;
	public var multAlpha:Float = 1;
	public var rating:String = 'unknown';
	public var texture:String = 'NOTE_assets';
	public var fallbackColor:Int = 0;

	public function new(strumTime:Float, noteData:Int, prevNote:Note, sustain:Bool, type:String, mustPress:Bool)
	{
		super();
		this.strumTime = strumTime;
		this.noteData = noteData;
		this.mustPress = mustPress;
		this.isSustainNote = sustain;
		this.prevNote = prevNote == null ? this : prevNote;
		applyType(type);
		loadSkin();
		y = -2000;
	}

	function applyType(t:String):Void
	{
		noteType = t;
		switch (t)
		{
			case '' | null:
			case 'Hurt Note':
				texture = 'HURTNOTE_assets';
				hitCausesMiss = true;
				noAnimation = true;
				missHealth = 0.3;
				hitHealth = 0;
				ignoreNote = mustPress;
				fallbackColor = 0xFF550000;
			case 'Alt Animation': animSuffix = '-alt';
			case 'No Animation': noAnimation = true;
			case 'GF Sing': gfNote = true;
			default:
				// кастомный тип: mods/custom_notetypes/<имя>.json
				var txt = Paths.getText('custom_notetypes/' + t + '.json');
				if (txt != null)
				{
					var j:Dynamic = Json.parse(txt);
					texture = Paths.fld(j, 'texture', texture);
					hitCausesMiss = Paths.fld(j, 'hitCausesMiss', false);
					noAnimation = Paths.fld(j, 'noAnimation', false);
					animSuffix = Paths.fld(j, 'animSuffix', '');
					gfNote = Paths.fld(j, 'gfNote', false);
					hitHealth = Paths.fld(j, 'hitHealth', hitHealth);
					missHealth = Paths.fld(j, 'missHealth', missHealth);
					earlyHitMult = Paths.fld(j, 'earlyHitMult', earlyHitMult);
					if (Paths.fld(j, 'ignoreNote', false) == true) ignoreNote = mustPress;
					var c:String = Paths.fld(j, 'color', '');
					if (c != '') fallbackColor = Std.parseInt('0xFF' + c);
				}
		}
	}

	function loadSkin():Void
	{
		var col = colArray[noteData];
		var atlas = Paths.getSparrowAtlas(texture);
		if (atlas == null && texture != 'NOTE_assets') atlas = Paths.getSparrowAtlas('NOTE_assets');
		if (atlas != null)
		{
			frames = atlas;
			antialiasing = true;
			animation.addByPrefix(col + 'Scroll', col + '0');
			if (isSustainNote)
			{
				animation.addByPrefix(col + 'holdend', col + ' hold end');
				if (col == 'purple') animation.addByPrefix('purpleholdend', 'pruple end hold');
				animation.addByPrefix(col + 'hold', col + ' hold piece');
			}
			setGraphicSize(Std.int(width * 0.7));
			updateHitbox();
			if (isSustainNote)
			{
				alpha = multAlpha = 0.6;
				animation.play(col + 'holdend');
				updateHitbox();
				isEnd = true;
				if (prevNote.isSustainNote)
				{
					prevNote.animation.play(colArray[prevNote.noteData] + 'hold');
					prevNote.scale.y *= Conductor.stepCrochet / 100 * 1.05 * PlayState.instance.songSpeed;
					prevNote.updateHitbox();
					prevNote.isEnd = false;
				}
			}
			else animation.play(col + 'Scroll');
		}
		else
		{
			var c = fallbackColor != 0 ? fallbackColor : fallbackColors[noteData];
			if (isSustainNote)
			{
				makeGraphic(36, 100, c);
				alpha = multAlpha = 0.6;
				scale.y = Conductor.stepCrochet * 0.45 * PlayState.instance.songSpeed / 100;
				updateHitbox();
			}
			else makeGraphic(Std.int(swagWidth) - 12, Std.int(swagWidth) - 12, c);
		}
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (mustPress)
		{
			canBeHit = strumTime > Conductor.songPosition - Conductor.safeZoneOffset * lateHitMult
				&& strumTime < Conductor.songPosition + Conductor.safeZoneOffset * earlyHitMult;
			if (strumTime < Conductor.songPosition - Conductor.safeZoneOffset && !wasGoodHit) tooLate = true;
		}
		else
		{
			canBeHit = false;
			if (strumTime <= Conductor.songPosition) wasGoodHit = true;
		}
		if (tooLate) multAlpha = 0.3;
	}

	// Upscroll/Downscroll: y = strumY ∓ 0.45 * (songPos - strumTime) * speed
	public function followStrum(s:StrumNote, speed:Float, down:Bool):Void
	{
		var dist = 0.45 * (Conductor.songPosition - strumTime) * speed;
		x = s.x + (s.width - width) / 2;
		var cy = s.y + s.height / 2;
		if (isSustainNote)
		{
			flipY = down;
			y = down ? cy + dist - height : cy - dist;
		}
		else y = down ? s.y + dist : s.y - dist;
		alpha = s.alpha * multAlpha;
	}
}
