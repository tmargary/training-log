/// Runs a pure calculation off the main thread, so the screen stays responsive.
@concurrent
func inBackground<Result: Sendable>(_ work: @Sendable () throws -> Result) async throws -> Result { try work() }
