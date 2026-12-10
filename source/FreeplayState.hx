package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import haxe.Json;
import openfl.utils.Assets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end
using StringTools;

typedef SongMeta = {name:String, folder:String, icon:String, color:Int, mod:String}

class FreeplayState extends FlxState
{
	var songs:Array<SongMeta> = [];
	var seen:Map<String, Bool> = new Map();
	var rows:Array<FlxText> = [];
	var icons:Array<HealthIcon> = [];
	var sel:Int = 0;
	var diffs:Array<String> = ['normal'];
	var diffSel:Int = 0;
	var diffTxt:FlxText;
	var bg:FlxSprite;
	var controls:MobileControls;

	function addSong(name:String, icon:String, col:Array<Int>, mod:String):Void
	{
		var folder = Paths.formatSong(name);
		var k = mod + '|' + folder;
		if (seen.exists(k)) return;
		seen.set(k, true);
		songs.push({name: name, folder: folder, icon: icon, color: FlxColor.fromRGB(col[0], col[1], col[2]), mod: mod});
	}

	function scan():Void
	{
		#if sys
		for (r in [''].concat(Paths.modList))
		{
			var base = Paths.modsRoot + (r == '' ? '' : '/' + r);
			var wd = base + '/weeks';
			if (FileSystem.exists(wd) && FileSystem.isDirectory(wd))
				for (f in FileSystem.readDirectory(wd))
					if (f.endsWith('.json'))
						try
						{
							var w:Dynamic = Json.parse(File.getContent(wd + '/' + f));
							var arr:Array<Dynamic> = Paths.fld(w, 'songs', []);
							for (s in arr) addSong(s[0], s[1], s[2] == null ? [146, 113, 253] : s[2], r);
						}
						catch (e:Dynamic) {}
			var dd = base + '/data';
			if (FileSystem.exists(dd) && FileSystem.isDirectory(dd))
				for (f in FileSystem.readDirectory(dd))
					if (FileSystem.isDirectory(dd + '/' + f)) addSong(f, 'face', [146, 113, 253], r);
		}
		#end
		if (Assets.exists('assets/data/songList.txt'))
			for (l in Assets.getText('assets/data/songList.txt').split('\n'))
			{
				var p = l.trim().split('|');
				if (p[0] != '') addSong(p[0], p.length > 1 ? p[1] : 'face', [146, 113, 253], '');
			}
	}

	override function create()
	{
		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		bg.color = 0xFF222233;
		add(bg);
		scan();
		for (s in songs)
		{
			Paths.currentMod = s.mod;
			var t = new FlxText(200, 0, 900, s.name, 40);
			add(t);
			rows.push(t);
			var ic = new HealthIcon(s.icon, false);
			add(ic);
			icons.push(ic);
		}
		diffTxt = new FlxText(0, 20, FlxG.width, '', 36);
		diffTxt.alignment = CENTER;
		add(diffTxt);
		if (songs.length == 0)
			add(new FlxText(40, 250, FlxG.width - 80, 'Песен нет. Положи моды сюда:\n' + Paths.modsRoot, 32));
		controls = new MobileControls(true);
		add(controls);
		loadDiffs();
		refresh();
		super.create();
	}

	function loadDiffs():Void
	{
		if (songs.length == 0) return;
		var s = songs[sel];
		Paths.currentMod = s.mod;
		diffs = [];
		for (d in ['easy', 'normal', 'hard'])
			if (Paths.exists('data/' + s.folder + '/' + s.folder + (d == 'normal' ? '' : '-' + d) + '.json')) diffs.push(d);
		if (diffs.length == 0) diffs = ['normal'];
		diffSel = Std.int(Math.max(0, diffs.indexOf('normal')));
	}

	function refresh():Void
	{
		for (i in 0...rows.length)
		{
			var o = i - sel;
			rows[i].visible = icons[i].visible = Math.abs(o) <= 2;
			rows[i].y = 230 + o * 70;
			icons[i].x = 60;
			icons[i].y = rows[i].y - 40;
			rows[i].alpha = icons[i].alpha = o == 0 ? 1 : 0.5;
		}
		if (songs.length > 0)
		{
			bg.color = songs[sel].color;
			diffTxt.text = '<  ' + diffs[diffSel].toUpperCase() + '  >' + (songs[sel].mod != '' ? '   [' + songs[sel].mod + ']' : '');
		}
	}

	function move(d:Int):Void
	{
		if (songs.length == 0) return;
		sel = (sel + songs.length + d) % songs.length;
		loadDiffs();
		refresh();
	}

	function play():Void
	{
		if (songs.length == 0) return;
		var s = songs[sel];
		Paths.currentMod = s.mod;
		var d = diffs[diffSel];
		var chart = Song.load(s.folder + (d == 'normal' ? '' : '-' + d), s.folder);
		if (chart == null)
		{
			diffTxt.text = 'Чарт не найден: data/' + s.folder;
			return;
		}
		PlayState.SONG = chart;
		PlayState.songFolder = s.folder;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		FlxG.switchState(new PlayState());
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (controls.up) move(-1);
		if (controls.down) move(1);
		if (controls.left && diffs.length > 0)
		{
			diffSel = (diffSel + diffs.length - 1) % diffs.length;
			refresh();
		}
		if (controls.right && diffs.length > 0)
		{
			diffSel = (diffSel + 1) % diffs.length;
			refresh();
		}
		if (controls.accept) play();
		if (controls.back) FlxG.switchState(new MainMenuState());
		for (t in FlxG.touches.list)
			if (t.justPressed && t.screenY > 90 && t.screenY < 380 && t.screenX > 150 && t.screenX < 1000)
			{
				var o = Math.round((t.screenY - 255) / 70);
				if (o == 0) play();
				else move(o);
			}
	}
}
