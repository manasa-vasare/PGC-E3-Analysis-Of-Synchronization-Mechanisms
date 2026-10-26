CC = gcc
CFLAGS = -Wall -O2
OMP_FLAGS = -fopenmp
PTHREAD_FLAGS = -pthread

SRCDIR = src
BINDIR = bin

TARGETS = $(BINDIR)/race $(BINDIR)/critical $(BINDIR)/atomic $(BINDIR)/barrier $(BINDIR)/semaphore $(BINDIR)/compare_sync

all: directories $(TARGETS)

directories:
	@mkdir -p $(BINDIR)

$(BINDIR)/race: $(SRCDIR)/race.c
	$(CC) $(CFLAGS) $(OMP_FLAGS) $< -o $@

$(BINDIR)/critical: $(SRCDIR)/critical.c
	$(CC) $(CFLAGS) $(OMP_FLAGS) $< -o $@

$(BINDIR)/atomic: $(SRCDIR)/atomic.c
	$(CC) $(CFLAGS) $(OMP_FLAGS) $< -o $@

$(BINDIR)/barrier: $(SRCDIR)/barrier.c
	$(CC) $(CFLAGS) $(OMP_FLAGS) $< -o $@

$(BINDIR)/semaphore: $(SRCDIR)/semaphore.c
	$(CC) $(CFLAGS) $(PTHREAD_FLAGS) $< -o $@

$(BINDIR)/compare_sync: $(SRCDIR)/compare_sync.c
	$(CC) $(CFLAGS) $(OMP_FLAGS) $< -o $@

run-race: $(BINDIR)/race
	./$(BINDIR)/race

run-critical: $(BINDIR)/critical
	./$(BINDIR)/critical

run-atomic: $(BINDIR)/atomic
	./$(BINDIR)/atomic

run-barrier: $(BINDIR)/barrier
	./$(BINDIR)/barrier

run-semaphore: $(BINDIR)/semaphore
	./$(BINDIR)/semaphore

run-compare: $(BINDIR)/compare_sync
	./$(BINDIR)/compare_sync

clean:
	rm -rf $(BINDIR) *.o *.exe race critical atomic barrier semaphore compare_sync
