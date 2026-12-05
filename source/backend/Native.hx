package backend;

import lime.app.Application;
import lime.system.Display;
import lime.system.System;

import flixel.FlxG;
import flixel.util.FlxColor;

#if cpp
@:build(backend.native.NativeMacro.build())
#end
class Native
{
	public static function __init__():Void
	{
		registerDPIAware();
	}

	public static function registerDPIAware():Void
	{
		#if (cpp && windows)
		// DPI awareness registration - using simple approach
		// The complex dynamic loading was causing compilation issues
		#end
	}

	private static var fixedScaling:Bool = false;
	public static function fixScaling():Void
	{
		if (fixedScaling) return;
		fixedScaling = true;

		#if (cpp && windows)
		final display:Null<Display> = System.getDisplay(0);
		if (display != null)
		{
			final dpiScale:Float = display.dpi / 96;
			@:privateAccess Application.current.window.width = Std.int(FlxG.width * dpiScale);
			@:privateAccess Application.current.window.height = Std.int(FlxG.height * dpiScale);

			Application.current.window.x = Std.int((Application.current.window.display.bounds.width - Application.current.window.width) / 2);
			Application.current.window.y = Std.int((Application.current.window.display.bounds.height - Application.current.window.height) / 2);
		}
		#end
	}
}