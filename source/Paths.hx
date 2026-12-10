package;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
import openfl.media.Sound;
import openfl.utils.Assets;
#if android
import lime.system.JNI;
#end
#if sys
import sys.FileSystem;
#end
using StringTools;

class Paths
{
	public static var modsRoot:String = 'mods';
	public static var currentMod:String = '';
	public static var modList:Array<String> = [];
	static var cache:Map<String, FlxGraphic> = new Map();

	public static function init():Void
	{
		var c:Array<String> = [];
		#if android
		c.push('/storage/emulated/0/PsychEngine');
		try
		{
			var ctx = JNI.createStaticMethod('org/haxe/lime/GameActivity', 'getContext', '()Landroid/content/Context;')();
			var dir = JNI.createMemberMethod('android/content/Context', 'getExternalFilesDir', '(Ljava/lang/String;)Ljava/io/File;')(ctx, null);
			c.push(JNI.createMemberMethod('java/io/File', 'getPath', '()Ljava/lang/String;')(dir));
		}
		catch (e:Dynamic) {}
		c.push('/storage/emulated/0/Android/data/com.psych.engine/files');
		#else
		c.push('.');
		#end
		#if sys
		for (p in c)
			try
			{
				FileSystem.createDirectory(p + '/mods');
				modsRoot = p + '/mods';
				break;
			}
			catch (e:Dynamic) {}
		refreshMods();
		#end
	}

	public static function refreshMods():Void
	{
		modList = [];
		#if sys
		var skip = ['custom_notetypes', 'custom_events', 'images', 'data', 'songs', 'characters', 'weeks', 'stages', 'sounds', 'music'];
		if (FileSystem.exists(modsRoot))
			for (f in FileSystem.readDirectory(modsRoot))
				if (FileSystem.isDirectory(modsRoot + '/' + f) && skip.indexOf(f) < 0) modList.push(f);
		#end
	}

	public static function modFile(key:String):Null<String>
	{
		#if sys
		if (currentMod != '')
		{
			var p = modsRoot + '/' + currentMod + '/' + key;
			if (FileSystem.exists(p)) return p;
		}
		var g = modsRoot + '/' + key;
		if (FileSystem.exists(g)) return g;
		#end
		return null;
	}

	public static function exists(key:String):Bool
		return modFile(key) != null || Assets.exists('assets/' + key);

	public static function hasImage(key:String):Bool
		return exists('images/' + key + '.png');

	public static function getText(key:String):Null<String>
	{
		#if sys
		var f = modFile(key);
		if (f != null) return sys.io.File.getContent(f);
		#end
		return Assets.exists('assets/' + key) ? Assets.getText('assets/' + key) : null;
	}

	public static function image(key:String):FlxGraphic
	{
		var ck = currentMod + '|' + key;
		if (cache.exists(ck)) return cache.get(ck);
		var bd:BitmapData = null;
		#if sys
		var f = modFile('images/' + key + '.png');
		if (f != null) try { bd = BitmapData.fromFile(f); } catch (e:Dynamic) {}
		#end
		if (bd == null && Assets.exists('assets/images/' + key + '.png')) bd = Assets.getBitmapData('assets/images/' + key + '.png');
		if (bd == null) return null;
		var g = FlxGraphic.fromBitmapData(bd, false, ck);
		g.persist = true;
		g.destroyOnNoUse = false;
		cache.set(ck, g);
		return g;
	}

	public static function getSparrowAtlas(key:String):FlxAtlasFrames
	{
		var g = image(key);
		var xml = getText('images/' + key + '.xml');
		return (g == null || xml == null) ? null : FlxAtlasFrames.fromSparrow(g, xml);
	}

	public static function sound(key:String):Sound
	{
		var s:Sound = null;
		#if sys
		var f = modFile(key + '.ogg');
		if (f != null) try { s = Sound.fromFile(f); } catch (e:Dynamic) {}
		#end
		if (s == null && Assets.exists('assets/' + key + '.ogg')) s = Assets.getSound('assets/' + key + '.ogg');
		return s;
	}

	public static function playSfx(key:String, vol:Float = 1):Void
	{
		var s = sound(key);
		if (s != null) FlxG.sound.play(s, vol);
	}

	public static function formatSong(s:String):String
		return s.trim().toLowerCase().replace(' ', '-');

	public static function fld(o:Dynamic, f:String, d:Dynamic):Dynamic
	{
		var v:Dynamic = o == null ? null : Reflect.field(o, f);
		return v == null ? d : v;
	}

	public static function parseF(s:String, d:Float):Float
	{
		var v = Std.parseFloat(s);
		return Math.isNaN(v) ? d : v;
	}
}
