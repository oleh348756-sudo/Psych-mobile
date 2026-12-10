package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxColor;

class StrumNote extends FlxSprite
{
	public var resetAnim:Float = 0;
	public var noteData:Int = 0;
	public var downScroll:Bool = false;
	public var sustainReduce:Bool = true;
	public var curAnimName:String = 'static';
	var hasAtlas:Bool = false;

	public function new(x:Float, y:Float, data:Int, player:Int)
	{
		super(x, y);
		noteData = data;
		var atlas = Paths.getSparrowAtlas('NOTE_assets');
		if (atlas != null)
		{
			hasAtlas = true;
			frames = atlas;
			antialiasing = true;
			var d = ['LEFT', 'DOWN', 'UP', 'RIGHT'][data];
			var l = d.toLowerCase();
			animation.addByPrefix('static', 'arrow' + d);
			animation.addByPrefix('pressed', l + ' press', 24, false);
			animation.addByPrefix('confirm', l + ' confirm', 24, false);
			setGraphicSize(Std.int(width * 0.7));
		}
		else makeGraphic(Std.int(Note.swagWidth) - 12, Std.int(Note.swagWidth) - 12, FlxColor.WHITE);
		updateHitbox();
		this.x += Note.swagWidth * data + 50 + FlxG.width / 2 * player;
		playAnim('static');
	}

	override function update(elapsed:Float):Void
	{
		if (resetAnim > 0)
		{
			resetAnim -= elapsed;
			if (resetAnim <= 0)
			{
				playAnim('static');
				resetAnim = 0;
			}
		}
		super.update(elapsed);
	}

	public function playAnim(anim:String, force:Bool = false):Void
	{
		curAnimName = anim;
		if (hasAtlas)
		{
			animation.play(anim, force);
			centerOffsets();
			centerOrigin();
		}
		else
			color = FlxColor.interpolate(0xFF202020, Note.fallbackColors[noteData], anim == 'confirm' ? 1 : (anim == 'pressed' ? 0.65 : 0.35));
	}
}
