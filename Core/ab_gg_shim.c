#include "xp/common/gg_memory.h"
#include "xp/common/gg_threads.h"
/* The pinned Apple port omits freeing the opaque wrapper. CMake renames
 * its destructor so this adapter can complete ownership cleanup. */
void AB_GG_Semaphore_DestroyStorage(GG_Semaphore* semaphore);
void GG_Semaphore_Destroy(GG_Semaphore* semaphore) {
    if (!semaphore) return;
    AB_GG_Semaphore_DestroyStorage(semaphore);
    GG_FreeMemory(semaphore);
}
