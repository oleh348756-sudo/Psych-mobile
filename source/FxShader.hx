package;

import flixel.system.FlxAssets.FlxShader;

class FxShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float gray;
		uniform float invert;
		uniform float aberration;
		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			vec4 c = texture2D(bitmap, uv);
			c.r = texture2D(bitmap, uv + vec2(aberration, 0.0)).r;
			c.b = texture2D(bitmap, uv - vec2(aberration, 0.0)).b;
			float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
			c.rgb = mix(c.rgb, vec3(l), gray);
			c.rgb = mix(c.rgb, vec3(c.a) - c.rgb, invert);
			gl_FragColor = c;
		}')
	public function new()
	{
		super();
		setFx(0, 0, 0);
	}

	public function setFx(g:Float, i:Float, a:Float):Void
	{
		data.gray.value = [g];
		data.invert.value = [i];
		data.aberration.value = [a];
	}
}
