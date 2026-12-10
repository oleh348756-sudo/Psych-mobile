package;

import flixel.FlxSprite;
import haxe.Json;
using StringTools;

class Character extends FlxSprite
{
	public var animOffsets:Map<String, Array<Float>> = new Map();
	public var isPlayer:Bool = false;
	public var curCharacter:String = 'bf';
	public var holdTimer:Float = 0;
	public var heyTimer:Float = 0;
	public var specialAnim:Bool = false;
	public var stunned:Bool = false;
	public var singDuration:Float = 4;
	public var idleSuffix:String = '';
	public var danceIdle:Bool = false;
	public var danceEveryNumBeats:Int = 2;
	public var healthIcon:String = 'face';
	public var healthColorArray:Array<Int> = [255, 0, 0];
	public var positionArray:Array<Float> = [0, 0];
	public var cameraPosition:Array<Float> = [0, 0];
	var danced:Bool = false;

	public function new(x:Float, y:Float, character:String = 'bf', isPlayer:Bool = false)
	{
		super(x, y);
		curCharacter = character;
		this.isPlayer = isPlayer;

		var txt = Paths.getText('characters/' + character + '.json');
		if (txt == null) txt = Paths.getText('characters/bf.json');
		var j:Dynamic = txt != null ? Json.parse(txt) : null;
		var atlas = j != null ? Paths.getSparrowAtlas(j.image) : null;
		if (atlas == null)
		{
			makeGraphic(180, 380, 0xFF6666AA); // заглушка без анимаций
			return;
		}
		frames = atlas;

		var anims:Array<Dynamic> = j.animations;
		for (a in anims)
		{
			var name:String = a.anim;
			var fps:Int = Paths.fld(a, 'fps', 24);
			var loop:Bool = Paths.fld(a, 'loop', false);
			var ind:Array<Int> = Paths.fld(a, 'indices', []);
			if (ind.length > 0) animation.addByIndices(name, a.name, ind, '', fps, loop);
			else animation.addByPrefix(name, a.name, fps, loop);
			var o:Array<Float> = Paths.fld(a, 'offsets', [0, 0]);
			animOffsets.set(name, [o[0], o[1]]);
		}

		var sc:Float = Paths.fld(j, 'scale', 1);
		if (sc != 1)
		{
			setGraphicSize(Std.int(width * sc));
			updateHitbox();
		}
		singDuration = Paths.fld(j, 'sing_duration', 4);
		healthIcon = Paths.fld(j, 'healthicon', 'face');
		positionArray = Paths.fld(j, 'position', [0, 0]);
		cameraPosition = Paths.fld(j, 'camera_position', [0, 0]);
		healthColorArray = Paths.fld(j, 'healthbar_colors', [255, 0, 0]);
		antialiasing = !Paths.fld(j, 'no_antialiasing', false);

		var fx:Bool = Paths.fld(j, 'flip_x', false);
		flipX = fx != isPlayer;
		if (flipX) swapLR();

		danceIdle = animation.getByName('danceLeft') != null && animation.getByName('danceRight') != null;
		danceEveryNumBeats = danceIdle ? 1 : 2;
		dance();
	}

	function swapLR():Void
	{
		for (s in ['', 'miss', '-alt'])
		{
			var l = animation.getByName('singLEFT' + s);
			var r = animation.getByName('singRIGHT' + s);
			if (l == null || r == null) continue;
			var f = r.frames;
			r.frames = l.frames;
			l.frames = f;
			var o = animOffsets.get('singRIGHT' + s);
			animOffsets.set('singRIGHT' + s, animOffsets.get('singLEFT' + s));
			animOffsets.set('singLEFT' + s, o);
		}
	}

	override function update(elapsed:Float):Void
	{
		if (animation.curAnim != null)
		{
			if (heyTimer > 0)
			{
				heyTimer -= elapsed;
				if (heyTimer <= 0)
				{
					if (specialAnim && (animation.curAnim.name == 'hey' || animation.curAnim.name == 'cheer'))
					{
						specialAnim = false;
						dance();
					}
					heyTimer = 0;
				}
			}
			else if (specialAnim && animation.curAnim.finished)
			{
				specialAnim = false;
				dance();
			}

			if (isPlayer)
			{
				if (animation.curAnim.name.startsWith('sing')) holdTimer += elapsed;
				else holdTimer = 0;
				if (animation.curAnim.name.endsWith('miss') && animation.curAnim.finished) playAnim('idle', true);
			}
			else
			{
				if (animation.curAnim.name.startsWith('sing')) holdTimer += elapsed;
				if (holdTimer >= Conductor.stepCrochet * 0.0011 * singDuration)
				{
					dance();
					holdTimer = 0;
				}
			}
			if (animation.curAnim.finished && animation.getByName(animation.curAnim.name + '-loop') != null)
				playAnim(animation.curAnim.name + '-loop');
		}
		super.update(elapsed);
	}

	public function dance():Void
	{
		if (specialAnim) return;
		if (danceIdle)
		{
			danced = !danced;
			playAnim((danced ? 'danceRight' : 'danceLeft') + idleSuffix);
		}
		else playAnim('idle' + idleSuffix);
	}

	public function playAnim(name:String, force:Bool = false, reversed:Bool = false, frame:Int = 0):Void
	{
		specialAnim = false;
		if (animation.getByName(name) == null) return;
		animation.play(name, force, reversed, frame);
		var o = animOffsets.get(name);
		if (o != null) offset.set(o[0], o[1]);
		else offset.set(0, 0);
		if (curCharacter.startsWith('gf'))
		{
			if (name == 'singLEFT') danced = true;
			else if (name == 'singRIGHT') danced = false;
			if (name == 'singUP' || name == 'singDOWN') danced = !danced;
		}
	}
}
