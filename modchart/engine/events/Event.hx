package modchart.engine.events;

import modchart.Manager;
import modchart.engine.events.EventType;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Event {
	public var name:String;
	public var modID:Int = -1;
	public var target:Float;

	public var type:EventType = EMPTY;

	public var beat:Float;
	public var player:Int;

	public var prev:Event = null;

	public var callback:Event->Void;
	public var parent:EventManager;

	private var mercy:Bool = false;

	public var fired:Bool = false;

	public var active:Bool = false;

	public function new(beat:Float, callback:Event->Void, parent:EventManager, ?mercy:Bool = false) {
		this.beat = beat;
		this.callback = callback;
		this.mercy = mercy;

		this.parent = parent;
	}

	public function update(curBeat:Float) {
		if (curBeat >= beat && callback != null) {
			callback(this);

			fired = !mercy;

			if (fired)
				callback = null;
		}
	}

	public function create() {}

	public inline function setModPercent(name, value, player) {
		parent.pf.setPercent(name, value, player);
	}

	public inline function setModPercentByID(id:Int, value:Float, player:Int) {
		@:privateAccess parent.pf.modifiers.__setUnsafe(id, value, player);
	}

	public inline function getModPercent(name, player):Float {
		return parent.pf.getPercent(name, player);
	}

	public inline function getModPercentByID(id:Int, player:Int):Float {
		return @:privateAccess parent.pf.modifiers.__getUnsafe(id, player);
	}

	inline public function getType():EventType {
		return type;
	}
}
