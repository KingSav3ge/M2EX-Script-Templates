// host.cpp - a small program that runs Quirrel scripts outside the game.
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Quirrel itself is fetched from its public repository by setup.py.
//
//   nut_host [--every-error] <entry> <folder> [<folder> ...]
//
// --every-error also prints the errors a script catches, with where they happened.
// require("a.b") looks for a/b.nut in each folder in turn, so a stand-in in an earlier folder hides the real file.
// The string and math libraries are there, as in the game; the game itself is not (world/world.nut stands in for it).
#include <squirrel.h>
#include <sqrat.h>
#include <sqmodules.h>
#include <sqstdaux.h>
#include <cstdarg>
#include <cstdio>
#include <string>
#include <vector>

static void onPrint(HSQUIRRELVM, const char *format, ...) {
    va_list args;
    va_start(args, format);
    vprintf(format, args);
    va_end(args);
}

static void onCompileMessage(HSQUIRRELVM, SQMessageSeverity severity, const char *text, const char *file, SQInteger line,
                             SQInteger column, const char *extra) {
    printf("COMPILE[%d] %s:%d:%d %s\n%s\n", (int)severity, file, (int)line, (int)column, text, extra ? extra : "");
}

struct Folders : ISqModulesFileAccess {
    std::vector<std::string> list;

    void destroy() override {}

    void resolveFileName(const char *requested, const char *, string &resolved) override {
        std::string name(requested);
        if (name.find('/') == std::string::npos)
            for (char &c : name)
                if (c == '.') c = '/';
        resolved = name.c_str();
    }

    bool readFile(const string &name, const char *, vector<char> &out, string &error) override {
        for (const std::string &folder : list) {
            FILE *file = fopen((folder + "/" + name.c_str() + ".nut").c_str(), "rb");
            if (!file) continue;
            for (int c = fgetc(file); c != EOF; c = fgetc(file)) out.push_back((char)c);
            fclose(file);
            out.push_back(0);
            return true;
        }
        error = (std::string("no file ") + name.c_str()).c_str();
        return false;
    }
};

int main(int count, char **args) {
    const bool everyError = count > 1 && std::string(args[1]) == "--every-error";
    if (everyError) {
        count--;
        args++;
    }
    if (count < 3) {
        printf("usage: nut_host [--every-error] <entry> <folder> [<folder> ...]\n");
        return 2;
    }
    HSQUIRRELVM vm = sq_open(1024);
    sq_setprintfunc(vm, onPrint, onPrint);
    sq_setcompilererrorhandler(vm, onCompileMessage);
    sqstd_seterrorhandlers(vm);
    sq_notifyallexceptions(vm, everyError);
    int result = 0;
    {
        // The module manager must be gone before the VM closes, hence this block.
        Folders folders;
        for (int i = 2; i < count; i++) folders.list.push_back(args[i]);
        SqModules modules(vm, &folders);
        modules.registerMathLib();
        modules.registerStringLib();
        sq_pushroottable(vm);
        HSQOBJECT root;
        sq_getstackobj(vm, -1, &root);
        modules.bindBaseLib(root);
        sq_pop(vm, 1);
        Sqrat::Object exports;
        Sqrat::string error;
        if (!modules.requireModule(args[1], true, "__main__", exports, error)) {
            printf("FAIL %s\n", error.c_str());
            result = 1;
        }
    }
    sq_close(vm);
    return result;
}
