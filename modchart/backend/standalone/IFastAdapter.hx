package modchart.backend.standalone;

/**
 * Optional fast-path adapter interface.
 * Engines implementing `IFastAdapter` populate a flat `FrameSnapshot` once per frame,
 * eliminating per-arrow and per-segment virtual calls inside the renderer hot loop.
 * Legacy `IAdapter` implementations remain untouched and are automatically wrapped
 * by `LegacyAdapterBridge`.
 */
interface IFastAdapter extends IAdapter {
	public function fillFrame(snapshot:FrameSnapshot):Void;
}
