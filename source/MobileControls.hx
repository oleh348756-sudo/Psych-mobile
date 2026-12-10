package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText;

class MobileControls extends FlxGroup
{
	public var hold:Array<Bool> = [false, false, false, false];
	public var pressed:Array<Bool> = [false, false, false, false];
	public var released:Array<Bool> = [false, false, false, false];
	public var up:Bool = false;
	public var down:Bool = false;
	public var left:Bool = false;
	public var right:Bool = false;
	public var accept:Bool = false;
	public var back:Bool = false;

	var menu:Bool;
	var boxes:Array<FlxSprite> = [];
	static var colors:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	public function new(menu:Bool)
	{
		super();
		this.menu = menu;
		if (menu)
		{
			// UP, DOWN, LEFT, RIGHT, OK, BACK
			var pos = [[170, 400], [170, 550], [20, 475], [320, 475], [FlxG.width - 190, 550], [FlxG.width - 360, 550]];
			var names = ['UP', 'DOWN', '<', '>', 'OK', 'BACK'];
			for (i in 0...6)
			{
				var b = new FlxSprite(pos[i][0], pos[i][1]).makeGraphic(140, 140, 0xFFFFFFFF);
				b.alpha = 0.25;
				add(b);
				boxes.push(b);
				var t = new FlxText(pos[i][0], pos[i][1] + 50, 140, names[i], 32);
				t.alignment = CENTER;
				add(t);
			}
		}
		else
			for (i in 0...4)
			{
				var w = Std.int(FlxG.width / 4);
				var b = new FlxSprite(i * w + 2, 0).makeGraphic(w - 4, FlxG.height, colors[i]);
				b.alpha = 0.12;
				add(b);
				boxes.push(b);
			}
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		back = false;
		#if android
		if (FlxG.android.justReleased.BACK) back = true;
		#end
		if (FlxG.keys.justPressed.ESCAPE) back = true;
		if (menu)
		{
			updateMenu();
			return;
		}

		var prev = hold.copy();
		for (i in 0...4)
		{
			hold[i] = false;
			pressed[i] = false;
		}
		// мультитач: каждый кадр пересчитываем колонки по всем активным касаниям, поэтому залипаний нет
		for (t in FlxG.touches.list)
			if (t.pressed)
			{
				var c = Std.int(Math.max(0, Math.min(3, Math.floor(t.screenX / (FlxG.width / 4)))));
				hold[c] = true;
				if (t.justPressed) pressed[c] = true;
			}
		var keys = [[FlxKey.D, FlxKey.LEFT], [FlxKey.F, FlxKey.DOWN], [FlxKey.J, FlxKey.UP], [FlxKey.K, FlxKey.RIGHT]];
		for (i in 0...4)
		{
			if (FlxG.keys.anyPressed(keys[i])) hold[i] = true;
			if (FlxG.keys.anyJustPressed(keys[i])) pressed[i] = true;
			if (hold[i] && !prev[i]) pressed[i] = true;
			released[i] = prev[i] && !hold[i];
			boxes[i].alpha = hold[i] ? 0.35 : 0.12;
		}
	}

	function updateMenu():Void
	{
		up = down = left = right = accept = false;
		for (b in boxes) b.alpha += (0.25 - b.alpha) * 0.2;
		for (t in FlxG.touches.list)
			if (t.justPressed)
				for (i in 0...6)
				{
					var b = boxes[i];
					if (t.screenX >= b.x && t.screenX <= b.x + b.width && t.screenY >= b.y && t.screenY <= b.y + b.height)
					{
						b.alpha = 0.6;
						switch (i)
						{
							case 0: up = true;
							case 1: down = true;
							case 2: left = true;
							case 3: right = true;
							case 4: accept = true;
							default: back = true;
						}
					}
				}
		var k = FlxG.keys.justPressed;
		if (k.UP || k.W) up = true;
		if (k.DOWN || k.S) down = true;
		if (k.LEFT || k.A) left = true;
		if (k.RIGHT || k.D) right = true;
		if (k.ENTER || k.SPACE) accept = true;
	}
}
