// Conditionally imports the stdlib's mutex, or swift-mutex's mutex.
// swift-mutex is only needed, and only linked as a dependency, on apple platforms.
// How ironic, that apple's own platform is the worst supported.

#if canImport(Darwin)
    @_exported import Mutex
#else
    @_exported import Synchronization
#endif
