package modchart.engine.events.types;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SetEvent extends Event {
	public function new(mod:String, beat:Float, target:Float, player:Int, parent:EventManager, ?preModID:Int = -1) {
		this.name = mod;
		this.target = target;
		this.player = player;

		super(beat, null, parent);
		this.modID = preModID >= 0 ? preModID : @:privateAccess parent.pf.modifiers.__findID(mod);
		this.callback = (_) -> {
			setModPercentByID(modID, target, player);
		};
		type = SET;
	}

	public static inline function createByID(modID:Int, beat:Float, target:Float, player:Int, parent:EventManager):SetEvent {
		return new SetEvent(null, beat, target, player, parent, modID);
	}
}
