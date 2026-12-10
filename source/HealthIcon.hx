package;

import flixel.FlxSprite;
using StringTools;

class HealthIcon extends FlxSprite
{
	public var char:String = '';
	var isPlayer:Bool;
	var twoFrames:Bool = false;

	public function new(char:String = 'bf', isPlayer:Bool = false)
	{
		super();
		this.isPlayer = isPlayer;
		changeIcon(char);
		scrollFactor.set();
	}

	public function changeIcon(c:String):Void
	{
		char = c;
		var g = Paths.image('icons/icon-' + c);
		if (g == null) g = Paths.image('icons/' + c);
		if (g == null) g = Paths.image('icons/icon-face');
		if (g == null)
		{
			makeGraphic(150, 150, 0xFFFFFFFF);
			twoFrames = false;
			return;
		}
		loadGraphic(g);
		twoFrames = width > height;
		loadGraphic(g, true, Math.floor(width / (twoFrames ? 2 : 1)), Math.floor(height));
		animation.add('i', twoFrames ? [0, 1] : [0], 0, false, isPlayer);
		animation.play('i');
		updateHitbox();
		antialiasing = !c.endsWith('-pixel');
	}

	public function setLosing(b:Bool):Void
	{
		if (twoFrames && animation.curAnim != null) animation.curAnim.curFrame = b ? 1 : 0;
	}
}
