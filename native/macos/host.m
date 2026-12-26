#include <stdio.h>

#include "../abi.h"

int main(int argc, char **argv) {
  if (argc != 3) {
    fprintf(stderr,
            "Usage: flutter_core_host <dart-runtime> <aot-snapshot>\n");
    return 2;
  }
  return fc_host_run(argv[1], argv[2]);
}
