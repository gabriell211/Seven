  uint32_t effects=section_count(c,4);for(uint32_t e=0;e<effects;e++){uint32_t ei=cu32(c);if(ei>=im.name_count)die("effect name out of bounds");}
 }
 im.code_count=section_count(c,21);im.code=(Instr*)xcalloc(im.code_count,sizeof(Instr));
 for(uint32_t i=0;i<im.code_count;i++){
  uint8_t raw=cbyte(c);im.code[i].op=stable_opcode(raw);im.code[i].a=cu32(c);im.code[i].b=cu32(c);(void)cu32(c);(void)cu64(c);
 }
 return im;
}
// Validate fixed operand reads once per instruction, before the VM runs.
static void check_syscall_arity(String name, uint32_t argc) {
  if (str_eq_c(name, "sys_obj_novo") && (argc & 1)) die("unpaired object member");
  if (str_eq_c(name, "sys_chamada_dinamica") && !argc) die("missing call target");
  if (argc < 1) {
    static const char *const required[] = {
      "sys_env", "sys_svbc_ambiente_virtual", "tamanho", "lista_tamanho", "sys_lista_pop",
      "sys_mapa_copia", "sys_iterador_novo", "sys_iterador_tem", "sys_iterador_atual",
      "sys_iterador_avanca", "sys_texto_tamanho", "sys_bytes_texto", "sys_bytes_hex",
      "sys_arquivo_existe", "arquivo_ler", "sys_arquivo_ler_texto", "sys_arquivo_ler_bytes",
      "sys_svbc_arquivo_virtual", "sys_mime_por_caminho", "sys_diretorio_cria",
      "sys_diretorio_remove_arvore", "sys_arquivo_remove", "sys_sha256", "sys_tcp_aceita",
      "sys_tcp_le", "sys_tcp_fecha", "sys_bit_nao"
    };
    for (size_t i = 0; i < sizeof(required) / sizeof(required[0]); ++i)
      if (str_eq_c(name, required[i])) die("missing syscall argument");
  }
  if (argc < 2) {
    static const char *const required[] = {
      "sys_num_mod", "sys_lista_coloca", "lista_coloca", "sys_lista_pega", "lista_pega",
      "sys_lista_remove", "sys_obj_pega", "sys_indice_pega", "sys_texto_caractere",
      "sys_texto_contem", "sys_bytes_coloca_byte", "sys_bytes_coloca_u32_be",
      "sys_bytes_coloca_u64_be", "sys_bytes_coloca_texto", "sys_bytes_pega",
      "sys_bytes_u32_be", "sys_svbc_arquivo_virtual_grava", "sys_caminho_seguro",
      "sys_arquivo_grava_texto", "arquivo_grava", "sys_arquivo_grava_bytes",
      "sys_diretorio_copia", "sys_arquivo_copia", "sys_arquivo_permissao",
      "sys_arquivo_link_simbolico", "sys_tcp_escuta", "sys_tcp_escreve", "sys_bit_e",
      "sys_bit_ou", "sys_falha"
    };
    for (size_t i = 0; i < sizeof(required) / sizeof(required[0]); ++i)
      if (str_eq_c(name, required[i])) die("missing syscall argument");
  }
  if (argc < 3) {
    static const char *const required[] = {
      "sys_lista_define", "lista_define", "sys_lista_insere", "sys_obj_define",
      "sys_indice_define", "sys_texto_fatia", "sys_bytes_define", "sys_bytes_texto_intervalo",
      "sys_vm_binaria"
    };
    for (size_t i = 0; i < sizeof(required) / sizeof(required[0]); ++i)
      if (str_eq_c(name, required[i])) die("missing syscall argument");
  }
  if (argc < 5) {
    static const char *const required[] = {
      "sys_windows_atalho_cria"
    };
    for (size_t i = 0; i < sizeof(required) / sizeof(required[0]); ++i)
      if (str_eq_c(name, required[i])) die("missing syscall argument");
  }
}

static Image load_image(const char*path){
 size_t n=0;uint8_t*b=read_file(path,&n);if(!b)die("cannot read bytecode image");Cursor c={b,n,0};need(&c,4);
 Image im={0};
 if(!memcmp(b,"SVB0",4)){c.pos=4;im=load_svbc0(&c);}
 else if(!memcmp(b,"SVBC",4)){c.pos=4;im=load_svbc1(&c);}
 else die("invalid bytecode magic");
 if(c.pos!=c.n)die("trailing bytes in bytecode image");
 for (uint32_t i = 0; i < im.field_count; i++) {
   Field *f = &im.fields[i];
   if (f->entry >= im.code_count) die("field entry out of bounds");
   if (f->locals > 1048576 || f->params > f->locals) die("invalid field layout");
 }
 for (uint32_t i = 0; i < im.code_count; i++) {
   Instr x = im.code[i];
   if (x.op > 24) die("unknown opcode");
   // The audited SVB0 seed can leave a dead jump after a return in
   // the last field. Taken jumps remain bounds-checked by the VM.
   int legacy_end = !im.stable && x.op == 11 && x.a == im.code_count &&
                    i > 0 && im.code[i - 1].op == 14;
   if ((x.op == 11 || x.op == 12) && x.a >= im.code_count && !legacy_end)
     die("invalid jump target");
   if (x.op == 13 && (x.a >= im.field_count || x.b != im.fields[x.a].params))
     die("invalid call signature");
   if (x.op == 19) {
     if (x.a >= im.name_count) die("invalid syscall name");
     check_syscall_arity(im.names[x.a], x.b);
   }
   if (x.op == 20 && x.a >= im.const_count) die("invalid constant");
 }
 free(b);
 return im;
}

static void vm_fail(VM*vm,const char*msg){vm->failed=1;snprintf(vm->error,sizeof(vm->error),"%s",msg);}
static void push(VM*vm,Value v){if(vm->sp==vm->stack_cap){vm->stack_cap=vm->stack_cap?vm->stack_cap*2:1024;vm->stack=(Value*)xrealloc(vm->stack,vm->stack_cap*sizeof(Value));}vm->stack[vm->sp++]=v;}
static Value pop(VM*vm){if(!vm->sp){vm_fail(vm,"stack underflow");return v_null();}return vm->stack[--vm->sp];}
static int field_index(Image*im,const char*name){for(uint32_t i=0;i<im->field_count;i++)if(str_eq_c(im->fields[i].name,name))return (int)i;return -1;}
static int field_index_string(Image*im,String name){for(uint32_t i=0;i<im->field_count;i++)if(str_eq(im->fields[i].name,name))return (int)i;return -1;}
static int field_index_entry(Image*im){int exact=field_index(im,"inicio");if(exact>=0)return exact;for(uint32_t i=0;i<im->field_count;i++){String n=im->fields[i].name;if(n.len>=7&&!memcmp(n.data+n.len-7,".inicio",7))return (int)i;}return -1;}
static void frame_push(VM*vm,Frame fr){if(vm->fp==vm->frame_cap){vm->frame_cap=vm->frame_cap?vm->frame_cap*2:256;vm->frames=(Frame*)xrealloc(vm->frames,vm->frame_cap*sizeof(Frame));}vm->frames[vm->fp++]=fr;}
static String value_key(Value v){return text(v);}

static Value binary(VM*vm,Value l,String op,Value r){if(str_eq_c(op,"=="))return v_bool(value_eq(l,r));if(str_eq_c(op,"!="))return v_bool(!value_eq(l,r));if(str_eq_c(op,"+")){if(l.tag==V_STRING||r.tag==V_STRING)return v_str(str_cat(text(l),text(r)));return v_int((int64_t)((uint64_t)number(l)+(uint64_t)number(r)));}if(str_eq_c(op,"-"))return v_int((int64_t)((uint64_t)number(l)-(uint64_t)number(r)));if(str_eq_c(op,"*"))return v_int((int64_t)((uint64_t)number(l)*(uint64_t)number(r)));if(str_eq_c(op,"/")){int64_t d=number(r);if(!d){vm_fail(vm,"division by zero");return v_null();}if(d==-1&&number(l)==INT64_MIN){vm_fail(vm,"division overflow");return v_null();}return v_int(number(l)/d);}if(str_eq_c(op,"%")){int64_t d=number(r);if(!d){vm_fail(vm,"modulo by zero");return v_null();}return v_int(d==-1?0:number(l)%d);}if(str_eq_c(op,"<")||str_eq_c(op,"<=")||str_eq_c(op,">")||str_eq_c(op,">=")){int cmp;if(l.tag==V_STRING&&r.tag==V_STRING){size_t n=l.as.s.len<r.as.s.len?l.as.s.len:r.as.s.len;cmp=memcmp(l.as.s.data,r.as.s.data,n);if(!cmp)cmp=l.as.s.len<r.as.s.len?-1:l.as.s.len>r.as.s.len?1:0;}else{int64_t a=number(l),b=number(r);cmp=a<b?-1:a>b?1:0;}if(str_eq_c(op,"<"))return v_bool(cmp<0);if(str_eq_c(op,"<="))return v_bool(cmp<=0);if(str_eq_c(op,">"))return v_bool(cmp>0);return v_bool(cmp>=0);}if(str_eq_c(op,"e"))return v_bool(truth(l)&&truth(r));if(str_eq_c(op,"ou"))return v_bool(truth(l)||truth(r));vm_fail(vm,"unknown binary operator");return v_null();}

// The local web server serves regular files only. Reject links in any
// untrusted path component, including Windows junctions and reparse points.
static int static_component_ok(const char *path, int directory) {
#ifdef _WIN32
  DWORD a = GetFileAttributesA(path);
  if (a == INVALID_FILE_ATTRIBUTES || (a & (FILE_ATTRIBUTE_REPARSE_POINT | FILE_ATTRIBUTE_DEVICE))) return 0;
  return !!(a & FILE_ATTRIBUTE_DIRECTORY) == directory;
#else
  struct stat st;
  if (lstat(path, &st) != 0) return 0;
  return directory ? S_ISDIR(st.st_mode) : S_ISREG(st.st_mode);
#endif
}

static Value static_file_path(String root, String request) {
  if (!root.len || memchr(root.data, 0, root.len) || (request.len && memchr(request.data, 0, request.len)))
    return v_str_c("");
  char *path = cstr(root);
  char *raw = cstr(request);
  char *part = raw;
  Value result = v_str_c("");
  while (*part == '/') ++part;
  for (;;) {
    char *slash = strchr(part, '/');
    if (slash) *slash = 0;
    const char *component = *part ? part : "index.html";
    size_t len = strlen(component);
    if ((!*part && slash) || component[len - 1] == '.' || component[len - 1] == ' ' ||
        strpbrk(component, ":\\") || strpbrk(component, "\r\n")) break;
    char *next = path_join_c(path, component);
    free(path);
    path = next;
    if (!static_component_ok(path, slash != NULL)) break;
    if (!slash) {
      result = v_str_c(path);
      break;
    }
    part = slash + 1;
  }
  free(raw);
  free(path);
  return result;
}

static Value syscall(VM*vm,String name,Value*args,uint32_t argc){
#define IS(x) str_eq_c(name,x)
 if(IS("terminal_diga")||IS("diga")){String s=text(argc?args[0]:v_null());fwrite(s.data,1,s.len,stdout);fputc('\n',stdout);return v_null();}
 if(IS("terminal_escreve")||IS("sys_terminal_escreve")){String s=text(argc?args[0]:v_null());fwrite(s.data,1,s.len,stdout);return v_null();}
 if(IS("sys_svbc_terminal_buffer_coloca")){String s=text(argc?args[0]:v_null());fwrite(s.data,1,s.len,stdout);return v_null();}
 if(IS("sys_env")){String nome=text(args[0]);char*chave=cstr(nome);char*valor=getenv(chave);free(chave);if(!valor)return v_variant0("Vazio");return v_variant1("Algo",v_str_c(valor));}
 if(IS("sys_svbc_ambiente_virtual")){String nome=text(args[0]);char*chave=cstr(nome);char*valor=getenv(chave);free(chave);if(!valor)return v_variant0("Vazio");return v_variant1("Algo",v_str_c(valor));}
 if(IS("sys_plataforma_atual")){
#ifdef _WIN32
  return v_str_c("windows");
#else
  return v_str_c("linux");
#endif
 }
 if(IS("sys_executavel_diretorio"))return v_str_c(seven_executable_dir);
 if(IS("sys_args")||IS("sys_svbc_argumentos_virtual")){List*l=list_new();for(int i=0;i<vm->arg_count;i++)list_push(l,v_str_c(vm->args[i]));return v_list(l);}
 if(IS("sys_tempo_agora"))return v_int((int64_t)time(NULL)*1000);
 if(IS("sys_svbc_relogio_virtual_ms"))return v_int((int64_t)time(NULL)*1000);
if(IS("sys_tempo_iso")){time_t agora=time(NULL);struct tm tmv;char buf[32];
#ifdef _WIN32
gmtime_s(&tmv,&agora);
#else
struct tm*tmp=gmtime(&agora);if(!tmp)return v_str_c("1970-01-01T00:00:00Z");tmv=*tmp;
#endif
strftime(buf,sizeof(buf),"%Y-%m-%dT%H:%M:%SZ",&tmv);return v_str_c(buf);}
if(IS("sys_svbc_relogio_virtual_iso")){time_t agora=time(NULL);struct tm tmv;char buf[32];
#ifdef _WIN32
gmtime_s(&tmv,&agora);
#else
struct tm*tmp=gmtime(&agora);if(!tmp)return v_str_c("1970-01-01T00:00:00Z");tmv=*tmp;
#endif
strftime(buf,sizeof(buf),"%Y-%m-%dT%H:%M:%SZ",&tmv);return v_str_c(buf);}
 if(IS("sys_svbc_relogio_virtual_avanca"))return v_null();
 if(IS("texto")||IS("texto_u64")||IS("sys_texto_num")||IS("sys_texto_u64"))return v_str(text(argc?args[0]:v_null()));
 if(IS("numero")||IS("sys_numero")||IS("sys_num_cast")||IS("U32")||IS("U64")||IS("Num")||IS("Byte")||IS("Real64"))return v_int(number(argc?args[0]:v_int(0)));
 if(IS("sys_num_mod")){int64_t d=number(args[1]);if(!d){vm_fail(vm,"modulo by zero");return v_null();}return v_int(d==-1?0:number(args[0])%d);}
 if(IS("tamanho")){Value x=args[0];if(x.tag==V_STRING)return v_int((int64_t)x.as.s.len);if(x.tag==V_LIST)return v_int((int64_t)x.as.list->len);if(x.tag==V_BYTES)return v_int((int64_t)x.as.bytes->len);if(x.tag==V_OBJECT)return v_int((int64_t)x.as.obj->len);return v_int(0);}
 if(IS("sys_lista_nova"))return v_list(list_new());
 if(IS("lista_tamanho")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_tamanho expects list");return v_null();}return v_int((int64_t)args[0].as.list->len);}
 if(IS("sys_lista_coloca")||IS("lista_coloca")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_coloca expects list");return v_null();}list_push(args[0].as.list,args[1]);return args[0];}
 if(IS("sys_lista_pega")||IS("lista_pega")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_pega expects list");return v_null();}size_t i=(size_t)number(args[1]);if(i>=args[0].as.list->len){vm_fail(vm,"list index out of bounds");return v_null();}return args[0].as.list->items[i];}
 if(IS("sys_lista_define")||IS("lista_define")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_define expects list");return v_null();}size_t i=(size_t)number(args[1]);if(i>=args[0].as.list->len){vm_fail(vm,"list define out of bounds");return v_null();}args[0].as.list->items[i]=args[2];return args[0];}
 if(IS("sys_lista_insere")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_insere expects list");return v_null();}list_insert(args[0].as.list,(size_t)number(args[1]),args[2]);return args[0];}
 if(IS("sys_lista_pop")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_pop expects list");return v_null();}List*l=args[0].as.list;if(!l->len){vm_fail(vm,"list pop from empty list");return v_null();}return l->items[--l->len];}
 if(IS("sys_lista_remove")){if(args[0].tag!=V_LIST){vm_fail(vm,"lista_remove expects list");return v_null();}List*l=args[0].as.list;size_t i=(size_t)number(args[1]);if(i>=l->len){vm_fail(vm,"list remove out of bounds");return v_null();}Value v=l->items[i];memmove(l->items+i,l->items+i+1,(l->len-i-1)*sizeof(Value));l->len--;return v;}
 if(IS("sys_mapa_copia")){
  if(args[0].tag!=V_OBJECT){vm_fail(vm,"mapa_copia expects object");return v_null();}
  Object*orig=args[0].as.obj;Object*copy=obj_new();
  for(size_t i=0;i<orig->len;i++){
   Value value=orig->pairs[i].value;
   if(value.tag==V_LIST){List*list=list_new();list_reserve(list,value.as.list->len);for(size_t j=0;j<value.as.list->len;j++)list_push(list,value.as.list->items[j]);value=v_list(list);}
   obj_set(copy,orig->pairs[i].key,value);
  }
  return v_obj(copy);
 }
 if(IS("sys_obj_novo")){Object*o=obj_new();for(uint32_t i=0;i+1<argc;i+=2)obj_set(o,value_key(args[i]),args[i+1]);Value t=obj_get_c(o,"__tipo");if(t.tag==V_STRING&&(str_eq_c(t.as.s,"lista")||str_eq_c(t.as.s,"Lista")))return v_list(list_new());return v_obj(o);}
