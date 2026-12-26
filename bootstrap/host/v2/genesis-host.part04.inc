static int vm_dynamic_call(VM *vm, uint32_t argc, size_t base) {
  if (argc < 1) {
    vm_fail(vm, "dynamic call missing target");
    return 0;
  }

  String campo_nome = text(vm->stack[base]);
  int alvo_indice = field_index_string(vm->img, campo_nome);
  if (alvo_indice < 0) {
    vm_fail(vm, "dynamic call target missing");
    return 0;
  }

  Field *alvo = &vm->img->fields[alvo_indice];
  if (argc - 1 != alvo->params) {
    vm_fail(vm, "dynamic call arity mismatch");
    return 0;
  }

  Value *novos_locais = (Value*)xcalloc(alvo->locals, sizeof(Value));
  for (uint32_t i = 0; i < argc - 1; i++) {
    novos_locais[i] = vm->stack[base + 1 + i];
  }

  vm->sp = base;
  Frame quadro = { vm->field, vm->ip, vm->locals, vm->local_count };
  frame_push(vm, quadro);
  vm->field = (uint32_t)alvo_indice;
  vm->ip = alvo->entry;
  vm->locals = novos_locais;
  vm->local_count = alvo->locals;
  return 1;
}

static int vm_run(Image *im, int argc, char **argv) {
  VM vm = {0};
  vm.img = im;
  vm.arg_count = argc;
  vm.args = argv;

  int entry = field_index_entry(im);
  if (entry < 0) die("entry field inicio missing");

  if (im->fields[entry].params > 1) die("invalid entry signature");
  vm.field = (uint32_t)entry;
  vm.ip = im->fields[entry].entry;
  vm.local_count = im->fields[entry].locals;
  vm.locals = (Value*)xcalloc(vm.local_count, sizeof(Value));

  if (im->fields[entry].params) {
    List *l = list_new();
    for (int i = 0; i < argc; i++) list_push(l, v_str_c(argv[i]));
    vm.locals[0] = v_list(l);
  }

  uint64_t steps = 0;
  while (!vm.failed) {
    if (++steps > 20000000000ULL) {
      vm_fail(&vm, "step limit");
      break;
    }

    if (vm.ip >= im->code_count) {
      vm_fail(&vm, "instruction pointer out of bounds");
      break;
    }

    Instr in = im->code[vm.ip++];
    switch (in.op) {
      case 0:
        return 0;
      case 1:
        if (in.a >= im->num_count) { vm_fail(&vm, "number constant out of bounds"); break; }
        push(&vm, v_int(im->nums[in.a]));
        break;
      case 2:
        if (in.a >= im->text_count) { vm_fail(&vm, "text constant out of bounds"); break; }
        push(&vm, v_str(im->texts[in.a]));
        break;
      case 3:
        if (in.a >= vm.local_count) { vm_fail(&vm, "local read out of bounds"); break; }
        push(&vm, vm.locals[in.a]);
        break;
      case 4:
        if (in.a >= vm.local_count) { vm_fail(&vm, "local write out of bounds"); break; }
        vm.locals[in.a] = pop(&vm);
        break;
      case 5: case 6: case 7: case 8: case 9:
      case 10: case 21: case 22: case 23: case 24: {
        Value r = pop(&vm), l = pop(&vm);
        const char *op = in.op == 5 ? "+" :
                         in.op == 6 ? "-" :
                         in.op == 7 ? "*" :
                         in.op == 8 ? "/" :
                         in.op == 9 ? "==" :
                         in.op == 10 ? "<" :
                         in.op == 21 ? "!=" :
                         in.op == 22 ? "<=" :
                         in.op == 23 ? ">" : ">=";
        String operador = { (char*)op, strlen(op) };
        push(&vm, binary(&vm, l, operador, r));
        break;
      }
      case 11:
        if (in.a >= im->code_count) vm_fail(&vm, "jump out of bounds");
        else vm.ip = in.a;
        break;
      case 12: {
        Value c = pop(&vm);
        if (!truth(c)) {
          if (in.a >= im->code_count) vm_fail(&vm, "conditional jump out of bounds");
          else vm.ip = in.a;
        }
        break;
      }
      case 13: {
        if (in.a >= im->field_count) { vm_fail(&vm, "call field out of bounds"); break; }
        Field *t = &im->fields[in.a];
        if (in.b != t->params || in.b > vm.sp) { vm_fail(&vm, "invalid call arity"); break; }
        Value *nl = (Value*)xcalloc(t->locals, sizeof(Value));
        size_t base = vm.sp - in.b;
        for (uint32_t i = 0; i < in.b; i++) nl[i] = vm.stack[base + i];
        vm.sp = base;
        Frame fr = { vm.field, vm.ip, vm.locals, vm.local_count };
        frame_push(&vm, fr);
        vm.field = in.a;
        vm.ip = t->entry;
        vm.locals = nl;
        vm.local_count = t->locals;
        break;
      }
      case 14: {
        Value ret = vm.sp ? pop(&vm) : v_null();
        Value *locais_concluidos = vm.locals;
        if (!vm.fp) {
          int codigo = (int)number(ret);
          free(locais_concluidos);
          return codigo;
        }
        Frame fr = vm.frames[--vm.fp];
        vm.field = fr.field;
        vm.ip = fr.ret_ip;
        vm.locals = fr.locals;
        vm.local_count = fr.local_count;
        free(locais_concluidos);
        push(&vm, ret);
        break;
      }
      case 15: {
        int64_t n = number(pop(&vm));
        if (n < 0 || n > 67108864) { vm_fail(&vm, "byte block size out of bounds"); break; }
        Bytes *b = bytes_new();
        bytes_reserve(b, (size_t)n);
        if (n) memset(b->data, 0, (size_t)n);
        b->len = (size_t)n;
        push(&vm, v_bytes(b));
        break;
      }
      case 16: {
        Value value = pop(&vm), index = pop(&vm), block = pop(&vm);
        if (block.tag != V_BYTES) { vm_fail(&vm, "byte block expected"); break; }
        size_t i = (size_t)number(index);
        if (i >= block.as.bytes->len) { vm_fail(&vm, "byte write out of bounds"); break; }
        block.as.bytes->data[i] = (uint8_t)number(value);
        break;
      }
      case 17: {
        Value index = pop(&vm), block = pop(&vm);
        if (block.tag != V_BYTES) { vm_fail(&vm, "byte block expected"); break; }
        size_t i = (size_t)number(index);
        if (i >= block.as.bytes->len) { vm_fail(&vm, "byte read out of bounds"); break; }
        push(&vm, v_int(block.as.bytes->data[i]));
        break;
      }
      case 18:
        break;
      case 19: {
        if (in.a >= im->name_count || in.b > vm.sp) {
          vm_fail(&vm, "invalid syscall operands");
          break;
        }
        size_t base = vm.sp - in.b;
        String syscall_nome = im->names[in.a];
        if (str_eq_c(syscall_nome, "sys_chamada_dinamica")) {
          vm_dynamic_call(&vm, in.b, base);
          break;
        }
        Value out = syscall(&vm, syscall_nome, in.b ? vm.stack + base : NULL, in.b);
        vm.sp = base;
        if (!vm.failed) push(&vm, out);
        break;
      }
      case 20:
        if (in.a >= im->const_count) { vm_fail(&vm, "constant out of bounds"); break; }
        push(&vm, im->consts[in.a]);
        break;
      default:
        vm_fail(&vm, "unsupported opcode");
        break;
    }
  }

  fprintf(
    stderr,
    "genesis-host: %s (field=%.*s ip=%u steps=%llu)\n",
    vm.error,
    (int)im->fields[vm.field].name.len,
    im->fields[vm.field].name.data,
    vm.ip,
    (unsigned long long)steps
  );
  return 1;
}

static int has_suffix(const char *text, const char *suffix) {
  size_t text_len = strlen(text);
  size_t suffix_len = strlen(suffix);
  return text_len >= suffix_len && memcmp(text + text_len - suffix_len, suffix, suffix_len) == 0;
}

static char *dirname_dup_c(const char *path) {
  const char *last_slash = strrchr(path, '/');
  const char *last_backslash = strrchr(path, '\\');
  const char *last = last_slash;
  if (last_backslash && (!last || last_backslash > last)) last = last_backslash;
  if (!last) return str_c(".").data;
  if (last == path) return str_n(path, 1).data;
  return str_n(path, (size_t)(last - path)).data;
}

// Resolve the actual binary even when invoked through PATH or a symbolic link.
static char *executable_directory(void) {
  char path[32768];
#ifdef _WIN32
  DWORD n = GetModuleFileNameA(NULL, path, (DWORD)sizeof(path));
  if (!n || n >= sizeof(path)) die("cannot locate executable");
#else
  ssize_t n = readlink("/proc/self/exe", path, sizeof(path));
  if (n <= 0 || (size_t)n >= sizeof(path)) die("cannot locate executable");
#endif
  path[n] = 0;
  return dirname_dup_c(path);
}

static char *installed_image(const char *name) {
  return path_join_c(seven_executable_dir, name);
}

static char *run_output;
static void cleanup_run_output(void) {
  if (run_output) {
    remove(run_output);
    free(run_output);
    run_output = NULL;
  }
}

static char *new_run_output(void) {
  if (atexit(cleanup_run_output) != 0) die("cannot register cleanup");
#ifdef _WIN32
  char dir[MAX_PATH + 1], path[MAX_PATH + 1];
  DWORD length = GetTempPathA(MAX_PATH + 1, dir);
  if (!length || length > MAX_PATH || !GetTempFileNameA(dir, "sev", 0, path))
    die("cannot create temporary image");
  run_output = str_c(path).data;
#else
  const char *dir = getenv("TMPDIR");
  char *path = path_join_c(dir && *dir ? dir : "/tmp", "seven-XXXXXX");
  int fd = mkstemp(path);
  if (fd < 0) die("cannot create temporary image");
  run_output = path;
  if (close(fd)) die("cannot close temporary image");
#endif
  return run_output;
}

static void verify_installation(void) {
  const char *images[] = {"seven.stage2.svbc", "seven.webbuild.svbc", "seven.webserve.svbc"};
  for (size_t i = 0; i < sizeof(images) / sizeof(images[0]); i++) {
    char *path = installed_image(images[i]);
    Image im = load_image(path);
    if (!im.stable || field_index_entry(&im) < 0) die("invalid installed image");
    free(path);
  }
  char *root = dirname_dup_c(seven_executable_dir);
  char *std = path_join_c(root, "std/base/lista.sev");
  if (!path_exists_c(std) || path_is_dir_c(std)) die("standard library not found");
  free(std);
  free(root);
}

int main(int argc, char **argv) {
  seven_executable_dir = executable_directory();
  const char *command = argc > 1 ? argv[1] : "";
  const char *image_path;
  int skip = 1;
  int check = !strcmp(command, "check");
  int run = !strcmp(command, "run");
  char *compiler_args[3];

  if (has_suffix(command, ".svbc")) {
    image_path = command;
    skip = 2;
  } else if (check || run || !strcmp(command, "build")) {
    if ((check && argc > 3) || (!check && !run && (argc < 3 || argc > 4))) {
      fprintf(stderr, "usage: seven check <input> | seven build <input> [output]\n");
      return 2;
    }
    image_path = installed_image("seven.stage2.svbc");
    skip = 2;
  } else if (!strcmp(command, "web") && argc >= 3 && !strcmp(argv[2], "build")) {
    image_path = installed_image("seven.webbuild.svbc");
    skip = 3;
  } else if (!strcmp(command, "serve") ||
             (!strcmp(command, "web") && argc >= 3 && !strcmp(argv[2], "serve"))) {
    image_path = installed_image("seven.webserve.svbc");
    skip = !strcmp(command, "serve") ? 2 : 3;
  } else {
    if (!strcmp(command, "doctor")) verify_installation();
    image_path = installed_image("seven.launcher.svbc");
  }

  Image im = load_image(image_path);
  if (!check && !run) return vm_run(&im, argc - skip, argv + skip);

  compiler_args[0] = argc >= 3 ? argv[2] : (char*)"seven.pkg";
  compiler_args[1] = check ? (char*)"" : new_run_output();
  compiler_args[2] = (char*)"--check";
  int code = vm_run(&im, check ? 3 : 2, compiler_args);
  if (code || check) return code;

  Image program = load_image(run_output);
  cleanup_run_output();
  return vm_run(&program, argc > 3 ? argc - 3 : 0, argc > 3 ? argv + 3 : NULL);
}
