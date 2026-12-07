import 'perf_counters_stub.dart'
    if (dart.library.io) 'perf_counters_native.dart'
    as platform;

/// One reading of a [PerfCounters]: totals since the counters opened, or
/// since the processes started.
final class const CounterReading({
  /// Instructions retired, in the modes [PerfCounters.modes] names.
  required final int instructions,

  /// CPU cycles, in the modes [PerfCounters.modes] names.
  required final int cycles,

  /// Instructions retired in kernel mode, where the counters were opened with
  /// `kernel: true` and the platform counts kernel mode apart.
  final int? kernelInstructions,

  /// CPU cycles in kernel mode, as [kernelInstructions].
  final int? kernelCycles,
}) {
  @override
  String toString() =>
      'CounterReading(instructions: $instructions, cycles: $cycles'
      '${kernelInstructions == null ? '' : ', kernel: $kernelInstructions'})';
}

/// The hardware counters of one or more processes, or of a set of CPUs:
/// instructions retired and CPU cycles, summed over every thread or CPU.
///
/// Instructions retired barely move with the load on the machine, where wall
/// time does, so they compare two runs of the same code on a busy host.
///
/// macOS reads the counters with `proc_pid_rusage`. That takes no privilege
/// and counts user and kernel mode together, so [modes] is `user+kernel`.
///
/// Linux opens `perf_event_open` counters on every thread of each process,
/// inherited by the threads and processes they start later. [modes] is
/// `user`, and `kernel: true` adds counters for kernel mode beside them. The
/// machine needs a PMU, which most virtual machines hide, and
/// `kernel.perf_event_paranoid` at 2 or below for user mode and at 1 or below
/// for kernel mode. A container also needs `perf_event_open` allowed by its
/// seccomp profile.
abstract interface class PerfCounters() {
  /// Opens the counters of [pids], or of this process when [pids] is null.
  ///
  /// Returns null where the platform, the machine or its permissions give
  /// none, after passing the reason to [onUnavailable]. Compiled to JavaScript
  /// or WebAssembly there are none.
  static PerfCounters? open({
    List<int>? pids,
    bool kernel = false,
    void Function(String reason)? onUnavailable,
  }) => platform.openPerfCounters(
    pids: pids,
    kernel: kernel,
    onUnavailable: onUnavailable,
  );

  /// Opens counters on [cpus] as a whole, which count whatever runs there,
  /// in every thread and in the kernel between them. Only Linux has them.
  ///
  /// The counters of a thread are saved and restored each time it sleeps and
  /// wakes. That is slow on a virtual machine, where the PMU registers trap,
  /// and the time it takes is charged to the thread. A counter of a CPU stays
  /// where it is, so it takes nothing from a program that sleeps often. The
  /// counts are those of a program only while it runs pinned to [cpus] with
  /// nothing else there.
  ///
  /// It takes `kernel.perf_event_paranoid` at 0 or below. Returns null as
  /// [open] does, after passing the reason to [onUnavailable].
  static PerfCounters? openCpus(
    List<int> cpus, {
    bool kernel = false,
    void Function(String reason)? onUnavailable,
  }) => platform.openCpuCounters(
    cpus: cpus,
    kernel: kernel,
    onUnavailable: onUnavailable,
  );

  /// The system interface behind the counters: `proc_pid_rusage` or
  /// `perf_event_open`.
  String get source;

  /// The modes [CounterReading.instructions] and [CounterReading.cycles]
  /// count: `user` or `user+kernel`.
  String get modes;

  /// The totals so far. They never decrease, also when a process or thread
  /// among the counted ones has exited.
  CounterReading read();

  /// Releases the counters. [read] must not be called afterwards.
  void close();
}
