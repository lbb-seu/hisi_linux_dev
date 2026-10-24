#include "ss_mpi_sys.h"
/* Intentionally reference a real MPP symbol; this ARM executable is never run here. */
int main(void) { return ss_mpi_sys_init(); }
