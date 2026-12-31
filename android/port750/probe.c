#include "hook.h"
#include <android/log.h>
#include <elf.h>
#include <link.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include <sys/stat.h>
#include <time.h>
#include <errno.h>
#include <pthread.h>
#include <unistd.h>
#include <jni.h>
#include "compiler_bridge.h"
#include "panel_750.h"

#define INFO(...) __android_log_print(ANDROID_LOG_INFO, "robloxexec750", __VA_ARGS__)
#define ERROR(...) __android_log_print(ANDROID_LOG_ERROR, "robloxexec750", __VA_ARGS__)

static uintptr_t engine_base;
static int build_matches;
static int probe_active;
static uint64_t last_probe_ms;
struct command_state { uintptr_t global; uint64_t key; };
static struct command_state command_states[64];
struct panel_bundle {
    uint8_t* bytes;
    size_t size;
    uint32_t count;
    struct { uint32_t offset; uint32_t size; } modules[512];
};
struct panel_state {
    uintptr_t global;
    unsigned next;
    int failed;
    int selected;
    uint64_t first_ms;
    const struct panel_bundle* bundle;
};
static struct panel_state panel_states[64];
static const uint64_t command_capabilities = UINT64_MAX;
static const char* panel_cache_dir =
    "/sdcard/Android/data/com.secondfrompl.robloxexec.legacytest/files/robloxexec";
static const char* panel_files_dir =
    "/sdcard/Android/data/com.secondfrompl.robloxexec.legacytest/files";
static const char* panel_cache_path =
    "/sdcard/Android/data/com.secondfrompl.robloxexec.legacytest/files/robloxexec/panel.bundle";
static const char* panel_url =
    "https://raw.githubusercontent.com/SecondFromPL/RobloxExec/main/updates/750/panel.bundle";
static JavaVM* updater_vm;
static jclass updater_class;
static jmethodID updater_method;
static struct panel_bundle* cached_panel;
static struct panel_bundle* downloaded_panel;
static int updater_state;
static int persisted_download;

static uint32_t read_u32(const uint8_t* bytes)
{
    return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8) |
           ((uint32_t)bytes[2] << 16) | ((uint32_t)bytes[3] << 24);
}

static uint32_t panel_crc32(const uint8_t* bytes, size_t size)
{
    uint32_t crc = UINT32_MAX;
    for (size_t i = 0; i < size; ++i) {
        crc ^= bytes[i];
        for (int bit = 0; bit < 8; ++bit)
            crc = (crc >> 1) ^ (0xedb88320u & (uint32_t)-(int)(crc & 1));
    }
    return ~crc;
}

static struct panel_bundle* parse_panel_bundle(uint8_t* bytes, size_t size)
{
    if (!bytes || size < 20 || size > 131072 || memcmp(bytes, "RE750PK1", 8) ||
        panel_crc32(bytes, size - 4) != read_u32(bytes + size - 4)) return NULL;
    uint32_t count = read_u32(bytes + 8);
    if (!count || count > 512) return NULL;
    struct panel_bundle* bundle = calloc(1, sizeof(*bundle));
    if (!bundle) return NULL;
    bundle->bytes = bytes;
    bundle->size = size;
    bundle->count = count;
    size_t at = 12;
    for (uint32_t i = 0; i < count; ++i) {
        if (at + 4 > size - 4) goto invalid;
        uint32_t length = read_u32(bytes + at);
        at += 4;
        if (!length || length > 1024 || length > size - 4 - at) goto invalid;
        bundle->modules[i].offset = (uint32_t)at;
        bundle->modules[i].size = length;
        at += length;
    }
    if (at != size - 4) goto invalid;
    return bundle;
invalid:
    free(bundle);
    return NULL;
}

static void free_panel_bundle(struct panel_bundle* bundle)
{
    if (bundle) {
        free(bundle->bytes);
        free(bundle);
    }
}

static struct panel_bundle* read_cached_panel(void)
{
    FILE* file = fopen(panel_cache_path, "rb");
    if (!file) return NULL;
    if (fseek(file, 0, SEEK_END)) {
        fclose(file);
        return NULL;
    }
    long length = ftell(file);
    if (length < 20 || length > 131072 || fseek(file, 0, SEEK_SET)) {
        fclose(file);
        return NULL;
    }
    uint8_t* bytes = malloc((size_t)length);
    size_t read = bytes ? fread(bytes, 1, (size_t)length, file) : 0;
    fclose(file);
    struct panel_bundle* bundle = read == (size_t)length
        ? parse_panel_bundle(bytes, (size_t)length) : NULL;
    if (!bundle) free(bytes);
    return bundle;
}

static int validate_panel_sources(const struct panel_bundle* bundle)
{
    for (uint32_t i = 0; i < bundle->count; ++i) {
        const char* source = (const char*)bundle->bytes + bundle->modules[i].offset;
        size_t bytecode_size = 0;
        char* bytecode = compile_encoded(source, bundle->modules[i].size, &bytecode_size);
        int valid = bytecode && bytecode_size > 0 && bytecode_size <= 279 && bytecode[0] != 0;
        free(bytecode);
        if (!valid) {
            ERROR("downloaded panel module %u did not compile", i);
            return 0;
        }
    }
    return 1;
}

static int save_panel_bundle(const struct panel_bundle* bundle)
{
    if (mkdir(panel_files_dir, 0700) && errno != EEXIST) return 0;
    if (mkdir(panel_cache_dir, 0700) && errno != EEXIST) return 0;
    char temporary[256];
    snprintf(temporary, sizeof(temporary), "%s.tmp", panel_cache_path);
    FILE* file = fopen(temporary, "wb");
    if (!file) return 0;
    int ok = fwrite(bundle->bytes, 1, bundle->size, file) == bundle->size &&
             fflush(file) == 0 && fsync(fileno(file)) == 0;
    if (fclose(file)) ok = 0;
    if (ok) ok = rename(temporary, panel_cache_path) == 0;
    if (!ok) unlink(temporary);
    return ok;
}

static void* save_panel_async(void* data)
{
    if (!save_panel_bundle(data)) {
        ERROR("panel cache write failed");
        __atomic_store_n(&persisted_download, 0, __ATOMIC_RELEASE);
    } else {
        INFO("working panel update saved to cache");
    }
    return NULL;
}

static void* update_panel(void* unused)
{
    (void)unused;
    JNIEnv* env = NULL;
    if (!updater_vm || (*updater_vm)->AttachCurrentThread(updater_vm, &env, NULL) != JNI_OK)
        goto done;
    char fresh_url[256];
    snprintf(fresh_url, sizeof(fresh_url), "%s?start=%lld", panel_url,
             (long long)time(NULL));
    jstring url = (*env)->NewStringUTF(env, fresh_url);
    jbyteArray result = url ? (jbyteArray)(*env)->CallStaticObjectMethod(
        env, updater_class, updater_method, url) : NULL;
    if ((*env)->ExceptionCheck(env)) {
        (*env)->ExceptionClear(env);
        ERROR("panel download failed; using cached or embedded panel");
    } else if (result) {
        jsize length = (*env)->GetArrayLength(env, result);
        if (length >= 20 && length <= 131072) {
            uint8_t* bytes = malloc((size_t)length);
            if (bytes) {
                (*env)->GetByteArrayRegion(env, result, 0, length, (jbyte*)bytes);
                struct panel_bundle* bundle = parse_panel_bundle(bytes, (size_t)length);
                if (bundle && validate_panel_sources(bundle)) {
                    __atomic_store_n(&downloaded_panel, bundle, __ATOMIC_RELEASE);
                    INFO("panel update ready: %u modules", bundle->count);
                } else {
                    ERROR("panel update invalid; using cached or embedded panel");
                    if (bundle) free_panel_bundle(bundle);
                    else free(bytes);
                }
            }
        }
        (*env)->DeleteLocalRef(env, result);
    }
    if (url) (*env)->DeleteLocalRef(env, url);
    (*updater_vm)->DetachCurrentThread(updater_vm);
done:
    __atomic_store_n(&updater_state, 2, __ATOMIC_RELEASE);
    return NULL;
}

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void* reserved)
{
    (void)reserved;
    updater_vm = vm;
    JNIEnv* env = NULL;
    if ((*vm)->GetEnv(vm, (void**)&env, JNI_VERSION_1_6) != JNI_OK) return JNI_VERSION_1_6;
    jclass local = (*env)->FindClass(env, "com/roblox/client/startup/RobloxExecHttp");
    if (!local || (*env)->ExceptionCheck(env)) {
        (*env)->ExceptionClear(env);
        ERROR("panel update helper unavailable");
        return JNI_VERSION_1_6;
    }
    updater_class = (jclass)(*env)->NewGlobalRef(env, local);
    (*env)->DeleteLocalRef(env, local);
    if (!updater_class) return JNI_VERSION_1_6;
    updater_method = (*env)->GetStaticMethodID(env, updater_class,
        "fetchPanelBundle", "(Ljava/lang/String;)[B");
    if (!updater_method || (*env)->ExceptionCheck(env)) {
        (*env)->ExceptionClear(env);
        ERROR("panel update method unavailable");
        return JNI_VERSION_1_6;
    }
    cached_panel = read_cached_panel();
    if (cached_panel) INFO("cached panel available: %u modules", cached_panel->count);
    pthread_t thread;
    __atomic_store_n(&updater_state, 1, __ATOMIC_RELEASE);
    if (pthread_create(&thread, NULL, update_panel, NULL) == 0) {
        pthread_detach(thread);
        INFO("panel update check started");
    } else {
        __atomic_store_n(&updater_state, 2, __ATOMIC_RELEASE);
        ERROR("panel update thread could not start");
    }
    return JNI_VERSION_1_6;
}

static int prepare_proto(uintptr_t proto, unsigned depth)
{
    if (!proto || depth > 32) return 0;
    uint8_t type = 0;
    memcpy(&type, (void*)(proto + 1), 1);
    if (type != 14) return 0;
    const uint64_t* cap_pointer = &command_capabilities;
    memcpy((void*)(proto + 0x28), &cap_pointer, sizeof(cap_pointer));
    uintptr_t children = 0;
    uint32_t count = 0;
    memcpy(&children, (void*)(proto + 0x90), 8);
    memcpy(&count, (void*)(proto + 0x98), 4);
    if (count > 1024 || (count && !children)) return 0;
    for (uint32_t i = 0; i < count; ++i) {
        uintptr_t child = 0;
        memcpy(&child, (void*)(children + (size_t)i * 8), 8);
        if (!prepare_proto(child, depth + 1)) return 0;
    }
    return 1;
}
struct call_context { void* function; };

static void run_loaded(void* L, void* context)
{
    struct call_context* call = context;
    void (*callint)(void*, void*, int, int) = (void*)(engine_base + 0x02374804);
    callint(L, call->function, 1, 0);
}
static const uint8_t expected_build[] = {
    0x30,0xaa,0xed,0x76,0xa7,0x8f,0x97,0x86,0x5a,0xf9,
    0xcf,0x76,0xc7,0xef,0x0c,0x50,0x05,0xcd,0xf4,0x40
};

static int find_engine(struct dl_phdr_info* info, size_t size, void* context)
{
    (void)size;
    (void)context;
    if (!info->dlpi_name || !strstr(info->dlpi_name, "libroblox.so")) return 0;
    engine_base = (uintptr_t)info->dlpi_addr;
    for (size_t i = 0; i < info->dlpi_phnum; ++i) {
        const ElfW(Phdr)* ph = &info->dlpi_phdr[i];
        if (ph->p_type != PT_NOTE) continue;
        const uint8_t* notes = (const void*)(engine_base + ph->p_vaddr);
        size_t offset = 0;
        while (ph->p_memsz - offset >= sizeof(ElfW(Nhdr))) {
            ElfW(Nhdr) note;
            memcpy(&note, notes + offset, sizeof(note));
            size_t name = ((size_t)note.n_namesz + 3) & ~(size_t)3;
            size_t desc = ((size_t)note.n_descsz + 3) & ~(size_t)3;
            if (name > ph->p_memsz - offset - sizeof(note) ||
                desc > ph->p_memsz - offset - sizeof(note) - name) break;
            if (note.n_type == NT_GNU_BUILD_ID && note.n_namesz == 4 &&
                note.n_descsz == sizeof(expected_build) &&
                !memcmp(notes + offset + sizeof(note), "GNU", 4) &&
                !memcmp(notes + offset + sizeof(note) + name, expected_build, sizeof(expected_build)))
                build_matches = 1;
            offset += sizeof(note) + name + desc;
        }
    }
    return 1;
}

static int execute_source(void* L, const char* name, const char* source, size_t length,
                          double* number)
{
    uintptr_t original_top = 0, stack = 0;
    memcpy(&original_top, (uint8_t*)L + 0x38, 8);
    memcpy(&stack, (uint8_t*)L + 0x40, 8);
    if (original_top < stack || original_top - stack > 1048576) return 0;
    size_t original_offset = original_top - stack;
    size_t bytecode_size = 0;
    char* bytecode = compile_encoded(source, length, &bytecode_size);
    if (!bytecode || !bytecode_size || bytecode[0] == 0) {
        ERROR("%s compile failed", name);
        free(bytecode);
        return 0;
    }
    int (*load)(void*, const char*, const char*, size_t, int) =
        (void*)(engine_base + 0x02356308);
    int load_status = load(L, name, bytecode, bytecode_size, 0);
    free(bytecode);
    uintptr_t loaded_top = 0, loaded_stack = 0;
    memcpy(&loaded_top, (uint8_t*)L + 0x38, 8);
    memcpy(&loaded_stack, (uint8_t*)L + 0x40, 8);
    int call_status = -1;
    uint32_t tag = 0;
    uint64_t value = 0;
    if (load_status && loaded_top >= loaded_stack + 16) {
        memcpy(&value, (void*)(loaded_top - 16), 8);
        memcpy(&tag, (void*)(loaded_top - 4), 4);
    }
    if (!load_status && loaded_top >= loaded_stack + 16 &&
        loaded_top - loaded_stack == original_offset + 16) {
        uintptr_t closure = 0, proto = 0;
        memcpy(&closure, (void*)(loaded_top - 16), 8);
        if (closure) memcpy(&proto, (void*)(closure + 0x18), 8);
        if (!prepare_proto(proto, 0))
            ERROR("%s prototype capability setup failed", name);
        struct call_context call = {(void*)(loaded_top - 16)};
        int (*pcall)(void*, void (*)(void*, void*), void*, ptrdiff_t, ptrdiff_t) =
            (void*)(engine_base + 0x023575bc);
        call_status = pcall(L, run_loaded, &call,
                            (ptrdiff_t)(loaded_top - 16 - loaded_stack), 0);
        uintptr_t result_top = 0, result_stack = 0;
        memcpy(&result_top, (uint8_t*)L + 0x38, 8);
        memcpy(&result_stack, (uint8_t*)L + 0x40, 8);
        if (result_top >= result_stack + 16 && result_top - result_stack <= 1048576) {
            memcpy(&value, (void*)(result_top - 16), 8);
            memcpy(&tag, (void*)(result_top - 4), 4);
        }
    }
    uintptr_t final_stack = 0;
    memcpy(&final_stack, (uint8_t*)L + 0x40, 8);
    uintptr_t restored_top = final_stack + original_offset;
    memcpy((uint8_t*)L + 0x38, &restored_top, 8);
    if (number) {
        *number = 0;
        if (!call_status && tag == 3) memcpy(number, &value, sizeof(*number));
    }
    if (strcmp(name, "=robloxexec750.place"))
        INFO("%s load=%d call=%d tag=%u value=0x%llx", name,
             load_status, call_status, tag, (unsigned long long)value);
    if ((load_status || call_status) && tag == 5 && value) {
        ERROR("%s error: %.256s", name, (const char*)(uintptr_t)(value + 24));
    }
    return load_status == 0 && call_status == 0;
}

static void run_command_file(void* L, uintptr_t global)
{
    const char* path = "/sdcard/Android/data/com.secondfrompl.robloxexec.legacytest/files/robloxexec/command.luau";
    struct stat status;
    if (stat(path, &status) != 0 || status.st_size <= 0 || status.st_size > 524288) return;
    uint64_t key = ((uint64_t)status.st_mtim.tv_sec << 32) ^
                   (uint32_t)status.st_mtim.tv_nsec ^ (uint64_t)status.st_size;
    struct command_state* state = NULL;
    for (size_t i = 0; i < 64; ++i) {
        if (command_states[i].global == global) { state = &command_states[i]; break; }
        if (!command_states[i].global && !state) state = &command_states[i];
    }
    if (!state || (state->global == global && state->key == key)) return;
    state->global = global;
    state->key = key;
    FILE* file = fopen(path, "rb");
    if (!file) { ERROR("command file could not be opened"); return; }
    char* source = malloc((size_t)status.st_size + 1);
    size_t size = source ? fread(source, 1, (size_t)status.st_size, file) : 0;
    fclose(file);
    if (!source || size != (size_t)status.st_size) {
        ERROR("command file could not be read");
        free(source);
        return;
    }
    source[size] = 0;
    double number;
    execute_source(L, "=robloxexec750.command", source, size, &number);
    free(source);
}

static void run_panel(void* L, uintptr_t global, uint64_t now_ms)
{
    struct panel_state* state = NULL;
    for (size_t i = 0; i < 64; ++i) {
        if (panel_states[i].global == global) { state = &panel_states[i]; break; }
        if (!panel_states[i].global && !state) state = &panel_states[i];
    }
    if (!state || state->failed >= 64) return;
    state->global = global;
    if (!state->selected) {
        if (!state->first_ms) state->first_ms = now_ms;
        if (__atomic_load_n(&updater_state, __ATOMIC_ACQUIRE) == 1 &&
            now_ms - state->first_ms < 8000) return;
        state->bundle = __atomic_load_n(&downloaded_panel, __ATOMIC_ACQUIRE);
        if (!state->bundle) state->bundle = cached_panel;
        state->selected = 1;
        INFO("panel source: %s", state->bundle ? "downloaded/cache" : "embedded");
    }
    unsigned count = state->bundle ? state->bundle->count : PANEL_750_MODULE_COUNT;
    if (state->next >= count) return;
    for (unsigned batch = 0; batch < 48 && state->next < count; ++batch) {
        unsigned index = state->next;
        const unsigned char* source = state->bundle
            ? state->bundle->bytes + state->bundle->modules[index].offset
            : panel_750_module_source + panel_750_modules[index].offset;
        size_t size = state->bundle
            ? state->bundle->modules[index].size : panel_750_modules[index].size;
        char name[48];
        snprintf(name, sizeof(name), "=robloxexec750.panel%u", index);
        double ready = 0;
        if (!execute_source(L, name, (const char*)source, size, &ready) || ready != 1) {
            state->failed++;
            state->next = 0;
            ERROR("panel module %u failed (retry %d)", index, state->failed);
            if (state->bundle) {
                state->bundle = state->bundle == cached_panel ? NULL : cached_panel;
                state->failed = 0;
                ERROR("falling back to %s panel", state->bundle ? "cached" : "embedded");
            }
            return;
        }
        state->next++;
    }
    if (state->next == count) {
        state->failed = 0;
        INFO("panel ready: %u %s modules", state->next,
             state->bundle ? "updated" : "embedded");
        if (state->bundle && state->bundle ==
                __atomic_load_n(&downloaded_panel, __ATOMIC_ACQUIRE) &&
            !__atomic_exchange_n(&persisted_download, 1, __ATOMIC_ACQ_REL)) {
            pthread_t thread;
            if (pthread_create(&thread, NULL, save_panel_async,
                               (void*)state->bundle) == 0)
                pthread_detach(thread);
            else
                __atomic_store_n(&persisted_download, 0, __ATOMIC_RELEASE);
        }
    }
}

static void* on_resume(void* L, void* second)
{
    if (L) {
        uintptr_t top, base, stack, global;
        memcpy(&top, (uint8_t*)L + 0x38, 8);
        memcpy(&base, (uint8_t*)L + 0x20, 8);
        memcpy(&stack, (uint8_t*)L + 0x40, 8);
        memcpy(&global, (uint8_t*)L + 0x18, 8);
        struct timespec now;
        clock_gettime(CLOCK_MONOTONIC, &now);
        uint64_t now_ms = (uint64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000;
        uint64_t previous_ms = __atomic_load_n(&last_probe_ms, __ATOMIC_RELAXED);
        if (top >= base && base >= stack && top - stack < 1048576 &&
            now_ms - previous_ms >= 500 &&
            !__atomic_exchange_n(&probe_active, 1, __ATOMIC_ACQ_REL)) {
            __atomic_store_n(&last_probe_ms, now_ms, __ATOMIC_RELAXED);
            double place_id = 0;
            const char* probe = "return game and game.PlaceId";
            if (execute_source(L, "=robloxexec750.place", probe, strlen(probe), &place_id)) {
                if (place_id > 0) {
                    run_panel(L, global, now_ms);
                    run_command_file(L, global);
                }
            }
            __atomic_store_n(&probe_active, 0, __ATOMIC_RELEASE);
        }
    }
    return second;
}

static void* on_callint(void* L, void* function)
{
    uintptr_t previous_stack = 0, top = 0;
    memcpy(&previous_stack, (uint8_t*)L + 0x40, 8);
    memcpy(&top, (uint8_t*)L + 0x38, 8);
    uintptr_t address = (uintptr_t)function;
    uintptr_t offset = address >= previous_stack && address <= top
        ? address - previous_stack : UINTPTR_MAX;
    on_resume(L, function);
    uintptr_t current_stack = 0;
    memcpy(&current_stack, (uint8_t*)L + 0x40, 8);
    return offset != UINTPTR_MAX && current_stack != previous_stack
        ? (void*)(current_stack + offset) : function;
}

__attribute__((constructor(200))) static void probe_start(void)
{
    if (dl_iterate_phdr(find_engine, NULL) != 1 || !build_matches) {
        ERROR("2.750 engine build ID mismatch or library unavailable");
        return;
    }
    static const uint32_t resume_prologue[4] = {
        0xa9bd7bfd, 0xa90157f6, 0xa9024ff4, 0x910003fd
    };
    if (memcmp((void*)(engine_base + 0x0415a458), resume_prologue, sizeof(resume_prologue))) {
        ERROR("lua_resume prologue mismatch");
        return;
    }
    if (hook_arm64_inline(engine_base + 0x0415a458, on_resume) != HOOK_OK) {
        ERROR("lua_resume hook failed");
        return;
    }
    INFO("2.750 lua_resume hook installed at %p", (void*)(engine_base + 0x0415a458));
    static const uint32_t callint_prologue[4] = {
        0xa9bb7bfd, 0xf9000bf9, 0xa9025ff8, 0xa90357f6
    };
    if (memcmp((void*)(engine_base + 0x02374804), callint_prologue,
               sizeof(callint_prologue)) != 0) {
        ERROR("luaD_callint prologue mismatch");
        return;
    }
    if (hook_arm64_inline(engine_base + 0x02374804, on_callint) != HOOK_OK)
        ERROR("luaD_callint hook failed");
    else
        INFO("2.750 luaD_callint hook installed");
}
