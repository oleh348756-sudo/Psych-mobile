package;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;

class MainMenuState extends FlxState
{
	var texts:Array<FlxText> = [];
	var sel:Int = 0;
	var controls:MobileControls;

	override function create()
	{
		FlxG.camera.bgColor = 0xFF14142B;
		if (FlxG.sound.music == null || !FlxG.sound.music.playing)
		{
			var m = Paths.sound('music/freakyMenu');
			if (m != null) FlxG.sound.playMusic(m, 0.7);
		}
		var title = new FlxText(0, 30, FlxG.width, "FRIDAY NIGHT FUNKIN'\nPSYCH ENGINE 0.6.3 - MOBILE", 40);
		title.alignment = CENTER;
		add(title);
		for (i in 0...4)
		{
			var t = new FlxText(0, 200 + i * 65, FlxG.width, '', 42);
			t.alignment = CENTER;
			add(t);
			texts.push(t);
		}
		var info = new FlxText(0, 140, FlxG.width, 'Моды: ' + Paths.modsRoot, 20);
		info.alignment = CENTER;
		add(info);
		controls = new MobileControls(true);
		add(controls);
		refresh();
		super.create();
	}

	function refresh():Void
	{
		var names = [
			'FREEPLAY',
			'DOWNSCROLL: ' + (FlxG.save.data.downScroll ? 'ON' : 'OFF'),
			'MIDDLESCROLL: ' + (FlxG.save.data.middleScroll ? 'ON' : 'OFF'),
			'RELOAD MODS'
		];
		for (i in 0...texts.length)
		{
			texts[i].text = names[i];
			texts[i].color = i == sel ? FlxColor.YELLOW : FlxColor.WHITE;
		}
	}

	function select():Void
	{
		switch (sel)
		{
			case 0: FlxG.switchState(new FreeplayState());
			case 1: FlxG.save.data.downScroll = !FlxG.save.data.downScroll;
			case 2: FlxG.save.data.middleScroll = !FlxG.save.data.middleScroll;
			default: Paths.refreshMods();
		}
		FlxG.save.flush();
		refresh();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (controls.up) sel = (sel + texts.length - 1) % texts.length;
		if (controls.down) sel = (sel + 1) % texts.length;
		if (controls.up || controls.down) refresh();
		if (controls.accept) select();
		for (t in FlxG.touches.list)
			if (t.justPressed)
				for (i in 0...texts.length)
					if (t.screenX > 380 && t.screenX < 900 && t.screenY >= texts[i].y && t.screenY <= texts[i].y + texts[i].height)
					{
						sel = i;
						select();
					}
	}
}
