# Analysis of Synchronization Mechanisms in Parallel Programs

[![Language: C](https://img.shields.io/badge/Language-C-00599C?logo=c)](https://en.wikipedia.org/wiki/C_(programming_language))
[![Parallel: OpenMP](https://img.shields.io/badge/Parallel-OpenMP-orange)](https://www.openmp.org/)
[![Threading: POSIX Threads](https://img.shields.io/badge/Threading-Pthreads%20%26%20Semaphores-blue)](https://man7.org/linux/man-pages/man7/pthreads.7.html)
[![Platform: Linux / Ubuntu](https://img.shields.io/badge/Platform-Ubuntu%2024.04%20LTS-E95420?logo=ubuntu)](https://ubuntu.com/)
[![Virtualization: VMware Workstation](https://img.shields.io/badge/VMware-Workstation%20Pro-gray?logo=vmware)](https://www.vmware.com/)

A comprehensive study and benchmark of synchronization mechanisms in shared-memory parallel programs. This repository evaluates **race conditions (unsynchronized access)**, **critical sections**, **atomic operations**, **barriers**, and **POSIX semaphores / OpenMP locks** across multiple thread counts (1, 2, 4, and 8 threads) to measure **correctness**, **execution time**, and **scalability**.

---

## Table of Contents

- [1. Objective](#1-objective)
- [2. System Requirements & Environment](#2-system-requirements--environment)
- [3. Theoretical Background](#3-theoretical-background)
  - [3.1 The Need for Synchronization](#31-the-need-for-synchronization)
  - [3.2 Race Conditions](#32-race-conditions)
  - [3.3 Critical Section](#33-critical-section)
  - [3.4 Atomic Operation](#34-atomic-operation)
  - [3.5 Barrier](#35-barrier)
  - [3.6 Semaphore & Mutex](#36-semaphore--mutex)
  - [3.7 Correctness vs. Performance vs. Scalability](#37-correctness-vs-performance-vs-scalability)
- [4. Architectural Diagram](#4-architectural-diagram)
- [5. Repository Structure](#5-repository-structure)
- [6. Environment Setup & Installation](#6-environment-setup--installation)
- [7. Source Programs Overview](#7-source-programs-overview)
- [8. Compilation & Execution](#8-compilation--execution)
- [9. Experimental Results & Verification](#9-experimental-results--verification)
  - [9.1 Verification of Individual Programs](#91-verification-of-individual-programs)
  - [9.2 Comparative Benchmark Results](#92-comparative-benchmark-results)
  - [9.3 Terminal Screenshots](#93-terminal-screenshots)
- [10. Comparative Analysis Table](#10-comparative-analysis-table)
- [11. Conclusion](#11-conclusion)

---

## 1. Objective

To implement, analyze, and benchmark synchronization mechanisms in shared-memory parallel programming:
1. Observe the failure mode of unsynchronized shared memory writes (**race conditions**).
2. Measure the synchronization overhead of mutual exclusion mechanisms (**critical sections** and **locks**).
3. Evaluate the efficiency of hardware-level indivisible operations (**atomic operations**).
4. Verify execution coordination and phase alignment using **barriers**.
5. Test thread safety using counting/binary **POSIX semaphores**.
6. Quantify the trade-offs between **correctness**, **performance**, and **scalability** across increasing thread counts (1, 2, 4, and 8 threads).

---

## 2. System Requirements & Environment

| Component | Specification | Purpose |
|---|---|---|
| **Host OS** | Windows 11 64-bit | Primary host platform |
| **Hypervisor** | VMware Workstation Pro | Virtualization layer hosting the guest Linux VM |
| **Guest OS** | Ubuntu 24.04 LTS / 22.04 LTS | Target guest environment for execution |
| **Compiler** | GCC 13.3.0 (`build-essential`) | C compilation with OpenMP runtime support |
| **Parallel APIs** | OpenMP (`libgomp`), POSIX Threads (`libpthread`) | Directives (`#pragma omp`) and POSIX semaphores |
| **Build System** | GNU Make | Automated compilation of all programs |

---

## 3. Theoretical Background

### 3.1 The Need for Synchronization
In shared-memory parallel programming, multiple threads share the same address space. When threads concurrently access and mutate a shared variable without coordination, their memory instructions interleave arbitrarily. Synchronization mechanisms ensure predictable sequencing and memory consistency.

### 3.2 Race Conditions
A race condition occurs when two or more threads perform concurrent read-modify-write operations on shared data where at least one access is a write. A statement like `counter++` is executed as three distinct machine-level steps:
1. **Read**: Fetch the current value of `counter` into a CPU register.
2. **Modify**: Increment the register value by 1.
3. **Write**: Store the updated value back into memory.

When two threads execute this sequence simultaneously, both may read the same initial value before either writes back its result, silently dropping one increment. Unsynchronized execution is fast because it has zero lock contention, but produces **unreliable and incorrect results**.

### 3.3 Critical Section
A critical section (`#pragma omp critical`) enforces mutual exclusion so that **only one thread** can execute the enclosed block of code at any given time. While it guarantees correctness, all other threads attempting to enter the block must wait in a queue. As the number of threads increases, lock contention grows, causing serialized bottlenecks and severe scalability degradation.

### 3.4 Atomic Operation
An atomic operation (`#pragma omp atomic`) leverages dedicated CPU hardware instructions (such as `LOCK CMPXCHG` or `LOCK XADD` on x86-64) to perform simple read-modify-write updates indivisibly. Because atomics avoid the heavy overhead of OS-level mutex acquisition and kernel context switches, they guarantee correctness while maintaining significantly higher throughput and scalability.

### 3.5 Barrier
A barrier (`#pragma omp barrier`) synchronizes the execution phases of a team of threads. Every thread must reach the barrier directive before any thread is permitted to continue. It does not protect shared variables directly, but coordinates multi-phase algorithms, introducing waiting overhead bounded by the slowest-running thread.

### 3.6 Semaphore & Mutex
A semaphore (`sem_t`) is a kernel- and library-supported synchronization primitive that maintains an internal counter. 
- `sem_wait(&semaphore)` decrements the counter, blocking if it equals zero.
- `sem_post(&semaphore)` increments the counter, waking a sleeping thread.

A binary semaphore (initialized to 1) functions as a mutual exclusion lock. Semaphores can also regulate access to resource pools by allowing up to $N$ threads concurrently.

### 3.7 Correctness vs. Performance vs. Scalability
Evaluating synchronization strategies requires balancing three interdependent dimensions:
- **Correctness**: Does the mechanism consistently yield exact, repeatable outcomes regardless of thread scheduling?
- **Performance**: How much execution time and CPU overhead does the mechanism introduce for a fixed thread count?
- **Scalability**: Does execution time remain stable or improve as thread counts increase, or does lock contention cause severe performance penalties?

---

## 4. Architectural Diagram

```mermaid
flowchart TD
    subgraph Threads["Thread Pool"]
        T0["Thread 0"]
        T1["Thread 1"]
        T2["Thread 2"]
        T3["Thread 3"]
    end

    subgraph SyncEngine["Synchronization Layer"]
        direction TB
        M1["1. None (Race Condition)<br>• No locking / zero overhead<br>• Race conditions & lost updates"]
        M2["2. Critical Section (#pragma omp critical)<br>• Serialized access via coarse-grained lock<br>• Correct, high contention at scale"]
        M3["3. Atomic Operation (#pragma omp atomic)<br>• Hardware-level indivisible instruction<br>• Correct, minimal overhead, scales well"]
        M4["4. Semaphore / Lock (sem_t / omp_lock_t)<br>• Token-based mutual exclusion<br>• Correct, moderate-to-high locking overhead"]
    end

    subgraph Target["Shared Resource"]
        SR[("Shared Counter Variable<br>counter++")]
    end

    T0 --> SyncEngine
    T1 --> SyncEngine
    T2 --> SyncEngine
    T3 --> SyncEngine

    SyncEngine --> Target
```

---

## 5. Repository Structure

```text
Analysis-Of-Synchronization-Mechanisms/
├── images/
│   ├── 01_apt_update.png                      # Package index update on Ubuntu VM
│   ├── 02_programs_race_critical_atomic.png   # Verification of race, critical, atomic
│   ├── 03_barrier_semaphore_compare.png       # Verification of barrier, semaphore, compare
│   ├── 04_compare_sync_benchmark_run1.png     # Benchmark output Run 1 (1, 2, 4, 8 threads)
│   └── 05_compare_sync_benchmark_run2.png     # Benchmark output Run 2 (reproducibility)
├── src/
│   ├── race.c                                 # Program 1: Unsynchronized race condition
│   ├── critical.c                             # Program 2: OpenMP critical section
│   ├── atomic.c                               # Program 3: OpenMP atomic increment
│   ├── barrier.c                              # Program 4: OpenMP phase barrier
│   ├── semaphore.c                            # Program 5: POSIX semaphore binary lock
│   └── compare_sync.c                         # Program 6: Comparative 4-way benchmark
├── .gitignore                                 # Git ignore patterns for build artifacts
├── Makefile                                   # Automated build configuration
└── README.md                                  # Experiment documentation and analysis
```

---

## 6. Environment Setup & Installation

### Step 1: Virtual Machine Preparation
1. Install **VMware Workstation Pro**.
2. Create a new virtual machine configured with **Ubuntu 24.04 LTS** (or 22.04 LTS).
3. Allocate at least **4 CPU cores** (or 8 logical threads) and **4 GB RAM** to allow thread scaling measurements.

### Step 2: System Update & Package Installation
Open a terminal in Ubuntu and install the GNU toolchain:

```bash
sudo apt update
sudo apt install build-essential -y
```

Verify compiler availability and OpenMP support:

```bash
gcc --version
echo '#include <omp.h>' | gcc -E -fopenmp -xc - > /dev/null && echo "OpenMP OK"
```

---

## 7. Source Programs Overview

### Program 1: Unsynchronized Race Condition (`src/race.c`)
- **Workload**: 10,000,000 iterations across parallel threads.
- **Mechanism**: No synchronization directive applied to `counter++`.
- **Expected Outcome**: Data race occurs; final counter is substantially less than 10,000,000.

### Program 2: Critical Section (`src/critical.c`)
- **Workload**: 10,000,000 iterations across parallel threads.
- **Mechanism**: Enclosed within `#pragma omp critical`.
- **Expected Outcome**: Exactly 10,000,000; high serial queueing penalty.

### Program 3: Atomic Operation (`src/atomic.c`)
- **Workload**: 10,000,000 iterations across parallel threads.
- **Mechanism**: Enforced with `#pragma omp atomic`.
- **Expected Outcome**: Exactly 10,000,000; minimal execution time and high hardware efficiency.

### Program 4: Barrier Synchronization (`src/barrier.c`)
- **Mechanism**: `#pragma omp barrier`.
- **Expected Outcome**: All threads print `"Thread X before barrier"` before any thread prints `"Thread X after barrier"`.

### Program 5: POSIX Semaphore (`src/semaphore.c`)
- **Workload**: Two POSIX threads executing 100,000 increments each.
- **Mechanism**: `sem_wait(&semaphore)` and `sem_post(&semaphore)` on a binary semaphore.
- **Expected Outcome**: Exactly 200,000.

### Program 6: Comparative Benchmark (`src/compare_sync.c`)
- **Workload**: 10,000,000 increments per configuration.
- **Configurations**: Compares None, Critical, Atomic, and Lock across **1, 2, 4, and 8 threads**.
- **Metrics Recorded**: Final count, Correctness status, and Wall-clock execution time (seconds).

---

## 8. Compilation & Execution

### Using Make (Recommended)

To compile all targets into the `bin/` directory:

```bash
make
```

To run individual targets via Make:

```bash
make run-race
make run-critical
make run-atomic
make run-barrier
make run-semaphore
make run-compare
```

To clean build artifacts:

```bash
make clean
```

### Manual Compilation via GCC

```bash
# 1. Race Condition
gcc src/race.c -fopenmp -o race
./race

# 2. Critical Section
gcc src/critical.c -fopenmp -o critical
./critical

# 3. Atomic Operation
gcc src/atomic.c -fopenmp -o atomic
./atomic

# 4. Barrier
gcc src/barrier.c -fopenmp -o barrier
./barrier

# 5. POSIX Semaphore
gcc src/semaphore.c -pthread -o semaphore
./semaphore

# 6. Comparative Benchmark
gcc src/compare_sync.c -fopenmp -o compare_sync
./compare_sync
```

You can also control thread counts directly via environment variables:

```bash
export OMP_NUM_THREADS=4
./atomic
```

---

## 9. Experimental Results & Verification

All tests were performed on an Ubuntu virtual machine hosted on VMware Workstation Pro.

### 9.1 Verification of Individual Programs

#### 1. Race Condition (`./race`)
```text
$ ./race
Counter=2873431
```
*Result:* **INCORRECT**. Out of 10,000,000 operations, over 7.1 million updates were lost due to unsynchronized interleaving of memory writes.

#### 2. Critical Section (`./critical`)
```text
$ ./critical
Counter=10000000
```
*Result:* **Correct**. Strict mutual exclusion ensured zero updates were lost.

#### 3. Atomic Operation (`./atomic`)
```text
$ ./atomic
Counter=10000000
```
*Result:* **Correct**. Hardware-level atomic increments guaranteed exact counts.

#### 4. Barrier Synchronization (`./barrier`)
```text
$ ./barrier
Thread 2 before barrier
Thread 1 before barrier
Thread 3 before barrier
Thread 0 before barrier
Thread 0 after barrier
Thread 2 after barrier
Thread 3 after barrier
Thread 1 after barrier
```
*Result:* **Verified**. All threads (0, 1, 2, 3) completed the "before barrier" phase before any thread was allowed to proceed past the barrier.

#### 5. POSIX Semaphore (`./semaphore`)
```text
$ ./semaphore
Counter=200000
```
*Result:* **Correct**. Two threads incrementing 100,000 times each produced exactly 200,000.

---

### 9.2 Comparative Benchmark Results

Below are the empirical measurements gathered from running `compare_sync` for 10,000,000 increments:

#### Run 1 (Primary Experimental Data)

| Mechanism | Threads | Expected Count | Final Count | Correctness | Time (seconds) |
|---|:---:|:---:|:---:|:---:|:---:|
| **None** | 1 | 10,000,000 | 10,000,000 | **Correct** | 0.0599 s |
| **Critical** | 1 | 10,000,000 | 10,000,000 | **Correct** | 0.2561 s |
| **Atomic** | 1 | 10,000,000 | 10,000,000 | **Correct** | 0.1454 s |
| **Lock** | 1 | 10,000,000 | 10,000,000 | **Correct** | 0.2532 s |
| | | | | | |
| **None** | 2 | 10,000,000 | 6,048,420 | <span style="color:red">**INCORRECT**</span> | 0.0852 s |
| **Critical** | 2 | 10,000,000 | 10,000,000 | **Correct** | 0.7425 s |
| **Atomic** | 2 | 10,000,000 | 10,000,000 | **Correct** | **0.2320 s** |
| **Lock** | 2 | 10,000,000 | 10,000,000 | **Correct** | 0.7945 s |
| | | | | | |
| **None** | 4 | 10,000,000 | 2,873,836 | <span style="color:red">**INCORRECT**</span> | 0.0831 s |
| **Critical** | 4 | 10,000,000 | 10,000,000 | **Correct** | 1.3629 s |
| **Atomic** | 4 | 10,000,000 | 10,000,000 | **Correct** | **0.2342 s** |
| **Lock** | 4 | 10,000,000 | 10,000,000 | **Correct** | 1.9177 s |
| | | | | | |
| **None** | 8 | 10,000,000 | 1,791,777 | <span style="color:red">**INCORRECT**</span> | 0.0845 s |
| **Critical** | 8 | 10,000,000 | 10,000,000 | **Correct** | 1.0776 s |
| **Atomic** | 8 | 10,000,000 | 10,000,000 | **Correct** | **0.2500 s** |
| **Lock** | 8 | 10,000,000 | 10,000,000 | **Correct** | 1.3638 s |

#### Run 2 (Reproducibility Verification)

| Mechanism | Threads | Final Count | Correctness | Time (seconds) |
|---|:---:|:---:|:---:|:---:|
| **None** | 1 | 10,000,000 | **Correct** | 0.0717 s |
| **Critical** | 1 | 10,000,000 | **Correct** | 0.2506 s |
| **Atomic** | 1 | 10,000,000 | **Correct** | 0.1463 s |
| **Lock** | 1 | 10,000,000 | **Correct** | 0.2458 s |
| **None** | 2 | 5,698,613 | <span style="color:red">**INCORRECT**</span> | 0.0763 s |
| **Critical** | 2 | 10,000,000 | **Correct** | 0.7769 s |
| **Atomic** | 2 | 10,000,000 | **Correct** | **0.1828 s** |
| **Lock** | 2 | 10,000,000 | **Correct** | 0.6725 s |
| **None** | 4 | 2,530,640 | <span style="color:red">**INCORRECT**</span> | 0.0843 s |
| **Critical** | 4 | 10,000,000 | **Correct** | 1.1289 s |
| **Atomic** | 4 | 10,000,000 | **Correct** | **0.2093 s** |
| **Lock** | 4 | 10,000,000 | **Correct** | 1.1458 s |
| **None** | 8 | 2,229,799 | <span style="color:red">**INCORRECT**</span> | 0.0858 s |
| **Critical** | 8 | 10,000,000 | **Correct** | 1.0734 s |
| **Atomic** | 8 | 10,000,000 | **Correct** | **0.2042 s** |
| **Lock** | 8 | 10,000,000 | **Correct** | 0.9989 s |

---

### 9.3 Terminal Screenshots

#### 1. System Package Update (`sudo apt update`)
![APT Update](images/01_apt_update.png)

#### 2. Compilation and Run: Race, Critical, and Atomic
![Programs Race, Critical, Atomic](images/02_programs_race_critical_atomic.png)

#### 3. Compilation and Run: Barrier, Semaphore, and Comparison
![Barrier and Semaphore](images/03_barrier_semaphore_compare.png)

#### 4. Scalability Benchmark Output (Run 1)
![Compare Sync Run 1](images/04_compare_sync_benchmark_run1.png)

#### 5. Scalability Benchmark Output (Run 2)
![Compare Sync Run 2](images/05_compare_sync_benchmark_run2.png)

---

## 10. Comparative Analysis Table

| Mechanism | Correctness | Relative Performance | Scalability Trend | Underlying Mechanism |
|---|:---:|:---:|:---:|---|
| **None (Race)** | **Incorrect** (Loss grows with threads) | **Fastest** (~0.05s - 0.08s) | **Degrades drastically** in correctness | Unsynchronized registers; frequent cache overwrites |
| **Critical Section** | **Correct** (100% accurate) | **Slowest** (~0.25s up to 1.36s) | **Poor scalability** (High contention overhead) | Software mutex locks; threads queue serially |
| **Atomic Operation** | **Correct** (100% accurate) | **Fast & Consistent** (~0.14s - 0.25s) | **Excellent scalability** (Low overhead across threads) | Hardware-level lock instruction (`LOCK XADD` / atomic bus) |
| **Lock (`omp_lock_t`)** | **Correct** (100% accurate) | **Slow** (~0.25s up to 1.91s) | **Poor-to-Moderate** (Serial bottleneck) | Explicit mutex lock acquisition and release |
| **Barrier** | **Coordination Only** | Phase overhead | **Moderate** (Bounded by slowest thread) | Thread synchronization point for execution phases |
| **Semaphore** | **Correct** (100% accurate) | **Moderate** | **Moderate** | OS-level counter with system call overhead |

---

## 11. Conclusion

1. **Unsynchronized access is catastrophic for correctness:** Without synchronization (`None`), runtime is artificially low because threads perform no coordination, but data races cause severe losses (e.g., losing over 82% of updates with 8 threads).
2. **Critical sections and locks guarantee correctness at high performance cost:** Both `#pragma omp critical` and `omp_lock_t` enforce serialized execution. As thread count increases, lock contention escalates, causing execution time to jump from ~0.25s (1 thread) to ~1.36s - 1.91s (4-8 threads).
3. **Atomic operations offer the optimal balance:** For basic read-modify-write operations on shared variables, `#pragma omp atomic` delivers exact correctness while maintaining near-constant execution times (~0.23s - 0.25s) across all thread counts due to low-level CPU hardware support.
4. **Coordination primitives serve distinct purposes:** Barriers do not protect memory locations from concurrent updates; instead, they enforce algorithmic step synchronization across parallel phases.
