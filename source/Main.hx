package;

import flixel.FlxG;
import flixel.FlxGame;
import openfl.display.Sprite;

class Main extends Sprite
{
	public function new()
	{
		super();
		Paths.init();
		addChild(new FlxGame(1280, 720, MainMenuState, 60, 60, true, false));
		FlxG.save.bind('psychmobile');
		if (FlxG.save.data.downScroll == null) FlxG.save.data.downScroll = false;
		if (FlxG.save.data.middleScroll == null) FlxG.save.data.middleScroll = false;
	}
}
