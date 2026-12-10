package;

import Song.SwagSong;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import haxe.Json;
import openfl.filters.ShaderFilter;
using StringTools;

typedef EventNote = {strumTime:Float, event:String, v1:String, v2:String}
typedef Rating = {name:String, score:Int, mod:Float, window:Float, hits:Int}

@:keep
class PlayState extends FlxState
{
	public static var instance:PlayState;
	public static var SONG:SwagSong;
	public static var songFolder:String = '';
	static inline var STRUM_X:Float = 42;
	static inline var STRUM_X_MIDDLE:Float = -278;
	static inline var RESYNC_MS:Float = 40;
	static var singAnims:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	static var legacyTypes:Array<String> = ['', 'Alt Animation', 'Hey!', 'Hurt Note', 'GF Sing', 'No Animation'];
	static var ratingNames:Array<String> = ['You Suck!', 'Shit', 'Bad', 'Bruh', 'Meh', 'Nice', 'Good', 'Great', 'Sick!', 'Perfect!!'];
	static var ratingLimits:Array<Float> = [0.2, 0.4, 0.5, 0.6, 0.69, 0.7, 0.8, 0.9, 1];

	public var songSpeed(default, set):Float = 1;
	public var health:Float = 1;
	public var boyfriend:Character;
	public var dad:Character;
	public var gf:Character;
	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;

	var gfGroup = new FlxTypedGroup<Character>();
	var dadGroup = new FlxTypedGroup<Character>();
	var bfGroup = new FlxTypedGroup<Character>();
	var charCache:Map<String, Character> = new Map();
	var basePos:Array<Array<Float>>; // 0 bf, 1 dad, 2 gf
	var baseCam:Array<Array<Float>>;
	var hideGf:Bool = false;
	var defaultCamZoom:Float = 0.9;
	var cameraSpeed:Float = 1;
	var camZooming:Bool = false;
	var camBopInterval:Int = 4;
	var camBopGame:Float = 0.015;
	var camBopHud:Float = 0.03;
	var gfSpeed:Int = 1;
	var camFollow:FlxPoint;
	var camFollowPos:FlxObject;
	var forcedCam:Bool = false;

	var notes:FlxTypedGroup<Note>;
	var unspawnNotes:Array<Note> = [];
	var deadNotes:Array<Note> = [];
	var eventNotes:Array<EventNote> = [];
	var strumLineNotes = new FlxTypedGroup<StrumNote>();
	var opponentStrums = new FlxTypedGroup<StrumNote>();
	var playerStrums = new FlxTypedGroup<StrumNote>();
	var strumY:Float = 50;
	var downScroll:Bool = false;
	var middleScroll:Bool = false;
	var ghostTapping:Bool = true;
	var noteKillOffset:Float = 350;

	var vocals:FlxSound;
	var vocalsOk:Bool = false;
	var healthBarBG:FlxSprite;
	var healthBar:FlxBar;
	var iconP1:HealthIcon;
	var iconP2:HealthIcon;
	var scoreTxt:FlxText;
	var countdownTxt:FlxText;
	var controls:MobileControls;

	var broken:Bool = false;
	var generatedMusic:Bool = false;
	var startingSong:Bool = true;
	var startedCountdown:Bool = false;
	var endingSong:Bool = false;
	var curStep:Int = 0;
	var lastHitStep:Int = -99999;
	var curBeat:Int = 0;
	var curSection:Int = 0;

	var combo:Int = 0;
	var songScore:Int = 0;
	var songMisses:Int = 0;
	var totalPlayed:Int = 0;
	var totalNotesHit:Float = 0;
	var ratingPercent:Float = 0;
	var ratingName:String = '?';
	var ratingFC:String = '';
	var ratingDefs:Array<Rating> = [
		{name: 'sick', score: 350, mod: 1, window: 45, hits: 0},
		{name: 'good', score: 200, mod: 0.67, window: 90, hits: 0},
		{name: 'bad', score: 100, mod: 0.34, window: 135, hits: 0},
		{name: 'shit', score: 50, mod: 0, window: 9999, hits: 0}
	];

	function set_songSpeed(v:Float):Float
	{
		if (notes != null && songSpeed > 0)
		{
			var r = v / songSpeed;
			for (n in notes.members) if (n != null && n.isSustainNote && !n.isEnd) { n.scale.y *= r; n.updateHitbox(); }
			for (n in unspawnNotes) if (n.isSustainNote && !n.isEnd) { n.scale.y *= r; n.updateHitbox(); }
		}
		noteKillOffset = Math.max(Conductor.stepCrochet, 350 / v);
		return songSpeed = v;
	}

	override function create()
	{
		instance = this;
		var instSnd = Paths.sound('songs/' + songFolder + '/Inst');
		if (instSnd == null)
		{
			broken = true;
			add(new FlxText(40, 300, FlxG.width - 80, 'Не найден songs/' + songFolder + '/Inst.ogg', 32));
			new FlxTimer().start(3, function(_) FlxG.switchState(new FreeplayState()));
			super.create();
			return;
		}
		Conductor.mapBPMChanges(SONG);
		Conductor.changeBPM(SONG.bpm);
		Conductor.songPosition = 0;
		songSpeed = SONG.speed;
		downScroll = FlxG.save.data.downScroll == true;
		middleScroll = FlxG.save.data.middleScroll == true;

		camGame = new FlxCamera();
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camHUD, false);

		loadStage();
		add(gfGroup);
		add(dadGroup);
		add(bfGroup);
		loadEvents();

		gf = addChar(2, SONG.gfVersion);
		dad = addChar(1, SONG.player2);
		boyfriend = addChar(0, SONG.player1);
		for (c in [gf, dad, boyfriend]) c.alpha = 1;
		if (dad.curCharacter.startsWith('gf') || hideGf) gf.visible = false;
		// precache для Change Character: все персонажи и иконки создаются заранее (alpha 0.00001)
		for (e in eventNotes)
			if (e.event == 'Change Character')
			{
				var c = addChar(charType(e.v1), e.v2.trim());
				Paths.image('icons/icon-' + c.healthIcon);
			}

		camFollow = new FlxPoint();
		camFollowPos = new FlxObject(0, 0, 1, 1);
		moveCamera(sectionCamType(0));
		camFollowPos.setPosition(camFollow.x, camFollow.y);
		add(camFollowPos);
		camGame.follow(camFollowPos, LOCKON, 1);
		camGame.zoom = defaultCamZoom;
		camGame.focusOn(camFollow);

		strumY = downScroll ? FlxG.height - 150 : 50;
		add(strumLineNotes);
		generateStrums(0);
		generateStrums(1);
		notes = new FlxTypedGroup<Note>();
		notes.cameras = [camHUD];
		add(notes);

		healthBarBG = new FlxSprite(0, downScroll ? FlxG.height * 0.11 : FlxG.height * 0.89);
		if (Paths.hasImage('healthBar')) healthBarBG.loadGraphic(Paths.image('healthBar'));
		else healthBarBG.makeGraphic(601, 19, FlxColor.BLACK);
		healthBarBG.screenCenter(X);
		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, FlxBarFillDirection.RIGHT_TO_LEFT, Std.int(healthBarBG.width - 8),
			Std.int(healthBarBG.height - 8), this, 'health', 0, 2);
		reloadHealthColors();
		iconP1 = new HealthIcon(boyfriend.healthIcon, true);
		iconP2 = new HealthIcon(dad.healthIcon, false);
		scoreTxt = new FlxText(0, healthBarBG.y + 40, FlxG.width, '', 20);
		scoreTxt.setFormat(null, 20, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		countdownTxt = new FlxText(0, FlxG.height / 2 - 60, FlxG.width, '', 90);
		countdownTxt.setFormat(null, 90, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		countdownTxt.alpha = 0;
		var hud:Array<FlxSprite> = [healthBarBG, healthBar, iconP1, iconP2, scoreTxt, countdownTxt];
		for (o in hud)
		{
			o.cameras = [camHUD];
			add(o);
		}
		controls = new MobileControls(false);
		controls.cameras = [camHUD];
		add(controls);

		generateSong(instSnd);
		recalc();
		startedCountdown = true;
		Conductor.songPosition = -Conductor.crochet * 5;
		super.create();
	}

	// ---------- загрузка ----------

	function loadStage():Void
	{
		var j:Dynamic = null;
		var t = Paths.getText('stages/' + SONG.stage + '.json');
		if (t != null) j = Json.parse(t);
		defaultCamZoom = Paths.fld(j, 'defaultZoom', 0.9);
		cameraSpeed = Paths.fld(j, 'camera_speed', 1);
		hideGf = Paths.fld(j, 'hide_girlfriend', false);
		basePos = [Paths.fld(j, 'boyfriend', [770, 100]), Paths.fld(j, 'opponent', [100, 100]), Paths.fld(j, 'girlfriend', [400, 130])];
		baseCam = [Paths.fld(j, 'camera_boyfriend', [0, 0]), Paths.fld(j, 'camera_opponent', [0, 0]), Paths.fld(j, 'camera_girlfriend', [0, 0])];
		if (Paths.hasImage('stageback') && Paths.hasImage('stagefront'))
		{
			var bg = new FlxSprite(-600, -200).loadGraphic(Paths.image('stageback'));
			bg.scrollFactor.set(0.9, 0.9);
			add(bg);
			var fr = new FlxSprite(-650, 600).loadGraphic(Paths.image('stagefront'));
			fr.setGraphicSize(Std.int(fr.width * 1.1));
			fr.updateHitbox();
			fr.scrollFactor.set(0.9, 0.9);
			add(fr);
		}
		else
		{
			var bg = new FlxSprite(-800, -400).makeGraphic(3200, 1800, 0xFF2A2A3A);
			bg.scrollFactor.set(0.9, 0.9);
			add(bg);
		}
	}

	function addChar(type:Int, name:String):Character
	{
		var key = type + '|' + name;
		if (charCache.exists(key)) return charCache.get(key);
		var c = new Character(0, 0, name, type == 0);
		var base = (type == 1 && name.startsWith('gf')) ? basePos[2] : basePos[type];
		c.x = base[0] + c.positionArray[0];
		c.y = base[1] + c.positionArray[1];
		c.alpha = 0.00001;
		(type == 0 ? bfGroup : (type == 1 ? dadGroup : gfGroup)).add(c);
		charCache.set(key, c);
		return c;
	}

	function loadEvents():Void
	{
		var evs:Array<Array<Dynamic>> = SONG.events.copy();
		var extra = Paths.getText('data/' + songFolder + '/events.json');
		if (extra != null)
		{
			var e2:Array<Array<Dynamic>> = Paths.fld(Reflect.field(Json.parse(extra), 'song'), 'events', []);
			evs = evs.concat(e2);
		}
		for (e in evs)
		{
			var list:Array<Dynamic> = e[1];
			for (ev in list)
				eventNotes.push({
					strumTime: e[0],
					event: ev[0],
					v1: ev[1] == null ? '' : Std.string(ev[1]),
					v2: ev[2] == null ? '' : Std.string(ev[2])
				});
		}
		eventNotes.sort(function(a, b) return a.strumTime < b.strumTime ? -1 : (a.strumTime > b.strumTime ? 1 : 0));
	}

	function generateStrums(player:Int):Void
	{
		for (i in 0...4)
		{
			var s = new StrumNote(middleScroll ? STRUM_X_MIDDLE : STRUM_X, strumY, i, player);
			s.downScroll = downScroll;
			if (player == 0 && middleScroll)
			{
				s.x += 310;
				if (i > 1) s.x += FlxG.width / 2 + 25;
				s.alpha = 0.35;
			}
			s.cameras = [camHUD];
			strumLineNotes.add(s);
			(player == 1 ? playerStrums : opponentStrums).add(s);
		}
	}

	function generateSong(instSnd:openfl.media.Sound):Void
	{
		for (si in 0...SONG.notes.length)
		{
			var sec = SONG.notes[si];
			for (n in sec.sectionNotes)
			{
				var raw:Int = Std.int(n[1]);
				if (raw < 0) continue;
				var t:Dynamic = n[3];
				var type:String = Std.isOfType(t, String) ? t : (Std.isOfType(t, Int) && t >= 0 && t < legacyTypes.length ? legacyTypes[t] : '');
				var must = sec.mustHitSection;
				if (raw > 3) must = !must;
				var data = raw % 4;
				var strumTime:Float = n[0];
				var prev:Note = unspawnNotes.length > 0 ? unspawnNotes[unspawnNotes.length - 1] : null;
				var note = new Note(strumTime, data, prev, false, type, must);
				note.sustainLength = n[2] == null ? 0 : n[2];
				if (sec.gfSection && raw < 4) note.gfNote = true;
				if (sec.altAnim && !must && note.animSuffix == '') note.animSuffix = '-alt';
				unspawnNotes.push(note);

				var floorSus = Math.floor(note.sustainLength / Conductor.stepCrochet);
				if (floorSus > 0)
					for (s in 0...floorSus + 1)
					{
						var old = unspawnNotes[unspawnNotes.length - 1];
						var sn = new Note(strumTime + Conductor.stepCrochet * s + Conductor.stepCrochet / songSpeed, data, old, true, type, must);
						sn.gfNote = note.gfNote;
						sn.animSuffix = note.animSuffix;
						unspawnNotes.push(sn);
					}
			}
		}
		unspawnNotes.sort(function(a, b)
		{
			if (a.strumTime < b.strumTime) return -1;
			if (a.strumTime > b.strumTime) return 1;
			return a.isSustainNote == b.isSustainNote ? 0 : (a.isSustainNote ? 1 : -1);
		});

		FlxG.sound.playMusic(instSnd, 1, false);
		FlxG.sound.music.pause();
		FlxG.sound.music.onComplete = endSong;
		vocals = new FlxSound();
		var v = SONG.needsVoices ? Paths.sound('songs/' + songFolder + '/Voices') : null;
		if (v != null)
		{
			vocals.loadEmbedded(v);
			vocalsOk = true;
		}
		FlxG.sound.list.add(vocals);
		generatedMusic = true;
	}

	function reloadHealthColors():Void
	{
		var d = dad.healthColorArray;
		var b = boyfriend.healthColorArray;
		healthBar.createFilledBar(FlxColor.fromRGB(d[0], d[1], d[2]), FlxColor.fromRGB(b[0], b[1], b[2]));
		healthBar.updateBar();
	}

	// ---------- главный цикл ----------

	override function update(elapsed:Float)
	{
		if (broken)
		{
			super.update(elapsed);
			return;
		}
		if (startedCountdown)
		{
			Conductor.songPosition += elapsed * 1000;
			if (startingSong && Conductor.songPosition >= 0) startSong();
		}
		super.update(elapsed);
		updateSteps();
		if (controls.back)
		{
			exitSong();
			return;
		}

		// камера
		var l = FlxMath.bound(elapsed * 2.4 * cameraSpeed, 0, 1);
		camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, l), FlxMath.lerp(camFollowPos.y, camFollow.y, l));
		if (camZooming)
		{
			var z = FlxMath.bound(1 - elapsed * 3.125, 0, 1);
			camGame.zoom = FlxMath.lerp(defaultCamZoom, camGame.zoom, z);
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, z);
		}

		// иконки здоровья
		var m = FlxMath.lerp(1, iconP1.scale.x, FlxMath.bound(1 - elapsed * 9, 0, 1));
		iconP1.scale.set(m, m);
		iconP2.scale.set(m, m);
		iconP1.updateHitbox();
		iconP2.updateHitbox();
		var off = healthBar.width * (FlxMath.remapToRange(healthBar.percent, 0, 100, 100, 0) * 0.01);
		iconP1.x = healthBar.x + off - 26;
		iconP2.x = healthBar.x + off - (iconP2.width - 26);
		iconP1.y = healthBarBG.y - 75;
		iconP2.y = healthBarBG.y - 75;
		iconP1.setLosing(healthBar.percent < 20);
		iconP2.setLosing(healthBar.percent > 80);

		if (health > 2) health = 2;
		if (health <= 0 && !endingSong)
		{
			die();
			return;
		}

		// ивенты из чарта
		while (eventNotes.length > 0 && eventNotes[0].strumTime <= Conductor.songPosition)
		{
			var e = eventNotes.shift();
			triggerEvent(e.event, e.v1, e.v2);
		}

		// спавн нот
		if (unspawnNotes.length > 0)
		{
			var time = 2000.0;
			if (songSpeed < 1) time /= songSpeed;
			while (unspawnNotes.length > 0 && unspawnNotes[0].strumTime - Conductor.songPosition < time)
			{
				var n = unspawnNotes.shift();
				n.cameras = [camHUD];
				notes.insert(0, n);
			}
		}

		// движение, попадания оппонента, пропуски
		if (generatedMusic)
			notes.forEachAlive(function(n:Note)
			{
				var strum = (n.mustPress ? playerStrums : opponentStrums).members[n.noteData];
				n.followStrum(strum, songSpeed, downScroll);
				if (!n.mustPress && n.wasGoodHit && !n.hitByOpponent && !n.ignoreNote) opponentNoteHit(n);
				if (strum.sustainReduce && n.isSustainNote && (n.mustPress || !n.ignoreNote)
					&& (!n.mustPress || n.wasGoodHit || (n.prevNote.wasGoodHit && !n.canBeHit)))
					clipSustain(n, strum);
				if (Conductor.songPosition > noteKillOffset + n.strumTime)
				{
					if (n.mustPress && !n.ignoreNote && !endingSong && (n.tooLate || !n.wasGoodHit)) noteMiss(n);
					killNote(n);
				}
			});

		handleInput();
		flushDead();
		updateScoreText();
	}

	function clipSustain(n:Note, s:StrumNote):Void
	{
		var center = s.y + s.height / 2;
		var r = new FlxRect(0, 0, n.frameWidth, n.frameHeight);
		if (downScroll)
		{
			if (n.y + n.height >= center)
			{
				r.height = Math.max(0, (center - n.y) / n.scale.y);
				r.y = n.frameHeight - r.height;
				n.clipRect = r;
			}
		}
		else if (n.y <= center)
		{
			r.y = (center - n.y) / n.scale.y;
			r.height = Math.max(0, r.height - r.y);
			n.clipRect = r;
		}
	}

	function killNote(n:Note):Void
	{
		if (!n.alive) return;
		n.kill();
		deadNotes.push(n);
	}

	function flushDead():Void
	{
		while (deadNotes.length > 0)
		{
			var d = deadNotes.pop();
			notes.remove(d, true);
			d.destroy();
		}
	}

	// ---------- ввод ----------

	function handleInput():Void
	{
		var holding = false;
		for (i in 0...4)
		{
			if (controls.hold[i]) holding = true;
			if (controls.pressed[i]) keyPress(i);
			var s = playerStrums.members[i];
			if (!controls.hold[i] && (s.curAnimName == 'pressed' || s.curAnimName == 'confirm')) s.playAnim('static');
		}
		notes.forEachAlive(function(n:Note)
		{
			if (n.isSustainNote && n.mustPress && n.canBeHit && !n.wasGoodHit && controls.hold[n.noteData]) goodNoteHit(n);
		});
		var a = boyfriend.animation.curAnim;
		if (a != null && boyfriend.holdTimer > Conductor.stepCrochet * 0.0011 * boyfriend.singDuration && a.name.startsWith('sing')
			&& !a.name.endsWith('miss') && !holding)
			boyfriend.dance();
	}

	function keyPress(i:Int):Void
	{
		var best:Note = null;
		notes.forEachAlive(function(n:Note)
		{
			if (n.noteData == i && n.mustPress && n.canBeHit && !n.tooLate && !n.wasGoodHit && !n.isSustainNote
				&& (best == null || n.strumTime < best.strumTime))
				best = n;
		});
		if (best != null) goodNoteHit(best);
		else if (!ghostTapping) noteMissPress(i);
		var s = playerStrums.members[i];
		if (s.curAnimName != 'confirm') s.playAnim('pressed');
	}

	function goodNoteHit(n:Note):Void
	{
		if (n.wasGoodHit) return;
		if (n.hitCausesMiss)
		{
			noteMiss(n);
			if (boyfriend.animation.getByName('hurt') != null)
			{
				boyfriend.playAnim('hurt', true);
				boyfriend.specialAnim = true;
			}
			n.wasGoodHit = true;
			killNote(n);
			return;
		}
		if (!n.isSustainNote)
		{
			combo++;
			popUpScore(n);
		}
		health += n.hitHealth;
		if (!n.noAnimation)
		{
			var c = n.gfNote ? gf : boyfriend;
			c.playAnim(singAnims[n.noteData] + n.animSuffix, true);
			c.holdTimer = 0;
		}
		else if (n.noteType == 'Hey!')
		{
			boyfriend.playAnim('hey', true);
			boyfriend.specialAnim = true;
			boyfriend.heyTimer = 0.6;
		}
		playerStrums.members[n.noteData].playAnim('confirm', true);
		if (vocalsOk) vocals.volume = 1;
		n.wasGoodHit = true;
		if (!n.isSustainNote) killNote(n);
	}

	function opponentNoteHit(n:Note):Void
	{
		if (!n.noAnimation)
		{
			var c = n.gfNote ? gf : dad;
			c.playAnim(singAnims[n.noteData] + n.animSuffix, true);
			c.holdTimer = 0;
		}
		else if (n.noteType == 'Hey!' && dad.animation.getByName('hey') != null)
		{
			dad.playAnim('hey', true);
			dad.specialAnim = true;
			dad.heyTimer = 0.6;
		}
		if (vocalsOk) vocals.volume = 1;
		var s = opponentStrums.members[n.noteData];
		s.playAnim('confirm', true);
		s.resetAnim = Conductor.stepCrochet * 1.5 / 1000;
		n.hitByOpponent = true;
		if (!n.isSustainNote) killNote(n);
	}

	function noteMiss(n:Note):Void
	{
		combo = 0;
		health -= n.missHealth;
		songMisses++;
		songScore -= 10;
		totalPlayed++;
		recalc();
		if (vocalsOk) vocals.volume = 0;
		(n.gfNote ? gf : boyfriend).playAnim(singAnims[n.noteData] + 'miss' + n.animSuffix, true);
		Paths.playSfx('sounds/missnote' + FlxG.random.int(1, 3), FlxG.random.float(0.1, 0.2));
	}

	function noteMissPress(i:Int):Void
	{
		combo = 0;
		health -= 0.05;
		songMisses++;
		songScore -= 10;
		totalPlayed++;
		recalc();
		if (vocalsOk) vocals.volume = 0;
		boyfriend.playAnim(singAnims[i] + 'miss', true);
		Paths.playSfx('sounds/missnote' + FlxG.random.int(1, 3), FlxG.random.float(0.1, 0.2));
	}

	// Sick ≤45мс, Good ≤90, Bad ≤135, иначе Shit (в рамках safeZone 166мс)
	function popUpScore(n:Note):Void
	{
		var diff = Math.abs(n.strumTime - Conductor.songPosition);
		var r = ratingDefs[3];
		for (d in ratingDefs)
			if (diff <= d.window)
			{
				r = d;
				break;
			}
		r.hits++;
		songScore += r.score;
		totalNotesHit += r.mod;
		totalPlayed++;
		n.rating = r.name;
		recalc();
		popRating(r);
	}

	function popRating(r:Rating):Void
	{
		var s:FlxSprite;
		if (Paths.hasImage(r.name))
		{
			s = new FlxSprite().loadGraphic(Paths.image(r.name));
			s.setGraphicSize(Std.int(s.width * 0.7));
			s.updateHitbox();
		}
		else
		{
			var colors:Array<FlxColor> = [FlxColor.CYAN, FlxColor.LIME, FlxColor.ORANGE, FlxColor.RED];
			var t = new FlxText(0, 0, 400, r.name.toUpperCase() + '!', 48);
			t.setFormat(null, 48, colors[ratingDefs.indexOf(r)], CENTER, OUTLINE, FlxColor.BLACK);
			s = t;
		}
		s.x = FlxG.width * 0.5 - s.width / 2;
		s.y = FlxG.height * 0.35;
		s.cameras = [camHUD];
		s.acceleration.y = 550;
		s.velocity.y -= FlxG.random.int(140, 175);
		add(s);
		FlxTween.tween(s, {alpha: 0}, 0.2, {startDelay: Conductor.crochet * 0.001, onComplete: function(_)
		{
			remove(s, true);
			s.destroy();
		}});
		if (combo >= 10)
    {
      			var c = new FlxText(FlxG.width * 0.5 - 200, FlxG.height * 0.35 + 70, 400, 'x' + combo, 36);
			c.setFormat(null, 36, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			c.cameras = [camHUD];
			c.acceleration.y = 600;
			c.velocity.y -= FlxG.random.int(140, 160);
			add(c);
			FlxTween.tween(c, {alpha: 0}, 0.2, {startDelay: Conductor.crochet * 0.001, onComplete: function(_)
			{
				remove(c, true);
				c.destroy();
			}});
		}
	}

	function recalc():Void
	{
		if (totalPlayed < 1)
		{
			ratingName = '?';
			ratingFC = '';
			return;
		}
		ratingPercent = Math.min(1, Math.max(0, totalNotesHit / totalPlayed));
		ratingName = ratingNames[ratingNames.length - 1];
		if (ratingPercent < 1)
			for (i in 0...ratingLimits.length)
				if (ratingPercent < ratingLimits[i])
				{
					ratingName = ratingNames[i];
					break;
				}
		ratingFC = '';
		if (ratingDefs[0].hits > 0) ratingFC = 'SFC';
		if (ratingDefs[1].hits > 0) ratingFC = 'GFC';
		if (ratingDefs[2].hits > 0 || ratingDefs[3].hits > 0) ratingFC = 'FC';
		if (songMisses > 0) ratingFC = songMisses < 10 ? 'SDCB' : 'Clear';
	}

	function updateScoreText():Void
	{
		scoreTxt.text = 'Score: ' + songScore + ' | Misses: ' + songMisses + ' | Rating: ' + ratingName
			+ (ratingName != '?' ? ' (' + (Math.floor(ratingPercent * 10000) / 100) + '%) - ' + ratingFC : '');
	}

	// ---------- шаги / биты / секции ----------

	function updateSteps():Void
	{
		var lc = Conductor.lastChange(Conductor.songPosition);
		if (lc.bpm != Conductor.bpm) Conductor.changeBPM(lc.bpm);
		var ns = lc.stepTime + Math.floor((Conductor.songPosition - lc.songTime) / Conductor.stepCrochet);
		if (ns < curStep) curStep = ns;
		else
			while (curStep < ns)
			{
				curStep++;
				if (curStep > lastHitStep)
				{
					lastHitStep = curStep;
					stepHit();
				}
			}
	}

	function stepHit():Void
	{
		if (curStep % 4 == 0)
		{
			curBeat = Math.floor(curStep / 4);
			beatHit();
		}
		updateSection();
		if (!startingSong && FlxG.sound.music.playing)
			if (Math.abs(FlxG.sound.music.time - Conductor.songPosition) > RESYNC_MS
				|| (vocalsOk && Math.abs(vocals.time - Conductor.songPosition) > RESYNC_MS))
				resync();
	}

	function beatHit():Void
	{
		iconP1.scale.set(1.2, 1.2);
		iconP2.scale.set(1.2, 1.2);
		iconP1.updateHitbox();
		iconP2.updateHitbox();
		danceIfIdle(gf, Math.round(gfSpeed * gf.danceEveryNumBeats));
		danceIfIdle(boyfriend, boyfriend.danceEveryNumBeats);
		danceIfIdle(dad, dad.danceEveryNumBeats);
		if (camZooming && camBopInterval > 0 && camGame.zoom < 1.35 && curBeat % camBopInterval == 0)
		{
			camGame.zoom += camBopGame;
			camHUD.zoom += camBopHud;
		}
		if (startingSong && curBeat >= -4 && curBeat <= -1) countdownTick(curBeat + 4);
	}

	function danceIfIdle(c:Character, every:Int):Void
	{
		if (c != null && every > 0 && curBeat % every == 0 && c.animation.curAnim != null && !c.animation.curAnim.name.startsWith('sing') && !c.stunned)
			c.dance();
	}

	function updateSection():Void
	{
		var ns = 0;
		var steps = 0;
		for (i in 0...SONG.notes.length)
		{
			if (curStep >= steps) ns = i;
			steps += SONG.notes[i].lengthInSteps;
		}
		if (ns != curSection)
		{
			curSection = ns;
			if (!forcedCam) moveCamera(sectionCamType(curSection));
		}
	}

	function countdownTick(i:Int):Void
	{
		countdownTxt.text = ['3', '2', '1', 'GO!'][i];
		countdownTxt.alpha = 1;
		FlxTween.tween(countdownTxt, {alpha: 0}, Conductor.crochet / 1000, {ease: FlxEase.cubeInOut});
		Paths.playSfx('sounds/' + ['intro3', 'intro2', 'intro1', 'introGo'][i], 0.6);
	}

	function startSong():Void
	{
		startingSong = false;
		FlxG.sound.music.play();
		if (vocalsOk) vocals.play();
		camZooming = true;
	}

	function resync():Void
	{
		if (vocalsOk) vocals.pause();
		FlxG.sound.music.play();
		Conductor.songPosition = FlxG.sound.music.time;
		if (vocalsOk && Conductor.songPosition <= vocals.length)
		{
			vocals.time = Conductor.songPosition;
			vocals.play();
		}
	}

	// ---------- камера ----------

	function sectionCamType(i:Int):Int
	{
		var s = SONG.notes[i];
		if (s == null) return 0;
		return s.gfSection ? 2 : (s.mustHitSection ? 0 : 1);
	}

	function charOf(type:Int):Character
		return type == 0 ? boyfriend : (type == 1 ? dad : gf);

	function charType(v:String):Int
	{
		return switch (v.trim().toLowerCase())
		{
			case 'gf' | 'girlfriend' | '2': 2;
			case 'dad' | 'opponent' | '1': 1;
			default: 0;
		}
	}

	function moveCamera(type:Int):Void
	{
		var c = charOf(type);
		var m = c.getMidpoint();
		var o = baseCam[type];
		switch (type)
		{
			case 1: camFollow.set(m.x + 150 + c.cameraPosition[0] + o[0], m.y - 100 + c.cameraPosition[1] + o[1]);
			case 0: camFollow.set(m.x - 100 - c.cameraPosition[0] + o[0], m.y - 100 + c.cameraPosition[1] + o[1]);
			default: camFollow.set(m.x + c.cameraPosition[0] + o[0], m.y + c.cameraPosition[1] + o[1]);
		}
		m.put();
	}

	// ---------- события ----------

	function triggerEvent(name:String, v1:String, v2:String):Void
	{
		switch (name)
		{
			case 'Hey!':
				var t = v1.trim().toLowerCase();
				var tm = Paths.parseF(v2, 0.6);
				if (t != 'gf' && t != 'girlfriend' && t != '1')
				{
					boyfriend.playAnim('hey', true);
					boyfriend.specialAnim = true;
					boyfriend.heyTimer = tm;
				}
				if (t != 'bf' && t != 'boyfriend' && t != '0')
				{
					gf.playAnim('cheer', true);
					gf.specialAnim = true;
					gf.heyTimer = tm;
				}
			case 'Set GF Speed':
				gfSpeed = Std.int(Math.max(1, Paths.parseF(v1, 1)));
			case 'Add Camera Zoom':
				if (camGame.zoom < 1.35)
				{
					camGame.zoom += Paths.parseF(v1, 0.015);
					camHUD.zoom += Paths.parseF(v2, 0.03);
				}
			case 'Camera Bop': // v1: каждые N битов (0 = выкл), v2: "зум игры,зум HUD"
				camBopInterval = Std.int(Paths.parseF(v1, 4));
				var p = v2.split(',');
				camBopGame = Paths.parseF(p[0], 0.015);
				camBopHud = Paths.parseF(p.length > 1 ? p[1] : '', 0.03);
			case 'Camera Follow Pos':
				var x = Std.parseFloat(v1);
				var y = Std.parseFloat(v2);
				if (Math.isNaN(x) && Math.isNaN(y)) forcedCam = false;
				else
				{
					forcedCam = true;
					camFollow.set(Math.isNaN(x) ? 0 : x, Math.isNaN(y) ? 0 : y);
				}
			case 'Play Animation':
				var c = switch (v2.trim().toLowerCase())
				{
					case 'bf' | 'boyfriend': boyfriend;
					case 'gf' | 'girlfriend': gf;
					default: dad;
				};
				c.playAnim(v1, true);
				c.specialAnim = true;
			case 'Screen Shake': // v1 для игры, v2 для HUD: "длительность,интенсивность"
				var vals = [v1, v2];
				var cams = [camGame, camHUD];
				for (i in 0...2)
				{
					var p = vals[i].split(',');
					var d = Paths.parseF(p[0], 0);
					var it = Paths.parseF(p.length > 1 ? p[1] : '', 0);
					if (d > 0 && it != 0) cams[i].shake(it, d);
				}
			case 'Camera Flash': // v1: HEX цвет, v2: "длительность,game|hud|all"
				var hex = v1.trim().replace('#', '').replace('0x', '');
				var col:Null<FlxColor> = FlxColor.fromString('#' + (hex == '' ? 'FFFFFF' : hex));
				var fc:FlxColor = col != null ? col : FlxColor.WHITE;
				var p = v2.split(',');
				var dur = Paths.parseF(p[0], 0.5);
				var tgt = p.length > 1 ? p[1].trim().toLowerCase() : 'hud';
				if (tgt == 'game' || tgt == 'all') camGame.flash(fc, dur);
				if (tgt == 'hud' || tgt == 'all') camHUD.flash(fc, dur);
			case 'Set Shader': // v1: gray|invert|chroma|none[,сила], v2: game|hud|all
				var p = v1.split(',');
				var eff = p[0].trim().toLowerCase();
				var amt = Paths.parseF(p.length > 1 ? p[1] : '', 1);
				var tgt = v2.trim().toLowerCase();
				var list = tgt == 'game' ? [camGame] : (tgt == 'hud' ? [camHUD] : [camGame, camHUD]);
				for (c in list)
				{
					if (eff == 'none')
					{
						c.setFilters([]);
						continue;
					}
					var sh = new FxShader();
					switch (eff)
					{
						case 'gray' | 'grayscale': sh.setFx(amt, 0, 0);
						case 'invert': sh.setFx(0, amt, 0);
						default: sh.setFx(0, 0, amt * 0.01);
					}
					c.setFilters([new ShaderFilter(sh)]);
				}
			case 'Change Character':
				changeCharacter(charType(v1), v2.trim());
			case 'Change Scroll Speed':
				var mult = Paths.parseF(v1, 1);
				var dur = Paths.parseF(v2, 0);
				if (dur <= 0) songSpeed = SONG.speed * mult;
				else FlxTween.tween(this, {songSpeed: SONG.speed * mult}, dur, {ease: FlxEase.linear});
		}
	}

	function changeCharacter(type:Int, name:String):Void
	{
		var cur = charOf(type);
		if (cur.curCharacter == name) return;
		var n = addChar(type, name); // уже в кэше после precache, подмена мгновенная
		var a = cur.alpha;
		cur.alpha = 0.00001;
		n.alpha = a;
		switch (type)
		{
			case 0:
				boyfriend = n;
				iconP1.changeIcon(n.healthIcon);
			case 1:
				dad = n;
				iconP2.changeIcon(n.healthIcon);
				gf.visible = !n.curCharacter.startsWith('gf') && !hideGf;
			default:
				gf = n;
		}
		reloadHealthColors();
	}

	// ---------- выход ----------

	function die():Void
	{
		endingSong = true;
		FlxG.sound.music.stop();
		if (vocalsOk) vocals.stop();
		Paths.playSfx('sounds/fnf_loss_sfx');
		FlxG.resetState();
	}

	function exitSong():Void
	{
		endingSong = true;
		FlxG.sound.music.stop();
		if (vocalsOk) vocals.stop();
		FlxG.switchState(new FreeplayState());
	}

	function endSong():Void
	{
		if (endingSong) return;
		endingSong = true;
		if (vocalsOk) vocals.stop();
		FlxG.switchState(new FreeplayState());
	}

	override function destroy():Void
	{
		if (vocalsOk && vocals != null) vocals.stop();
		super.destroy();
	}
}
