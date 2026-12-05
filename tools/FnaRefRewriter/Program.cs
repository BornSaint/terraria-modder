// Troca, num assembly já compilado, as referências ao FNA do wine-mono
// (ex.: WineMono.FNA 26.8) pelas Microsoft.Xna.Framework* que o Terraria.exe usa.
// Motivo: no Linux compilamos contra os encaminhadores de tipo do wine-mono e o
// compilador grava o assembly de destino (WineMono.FNA). Com a referência
// reescrita, o mod não depende da versão do FNA que o Proton traz.
// Só mexe em metadados. Idempotente: sem referência ao FNA, não altera nada.
//
// Uso: FnaRefRewriter <pasta-dos-encaminhadores> <nome-do-fna> <dll>...
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Mono.Cecil;

static class Program
{
    static int Main(string[] args)
    {
        if (args.Length < 3)
        {
            Console.Error.WriteLine("Uso: FnaRefRewriter <pasta-dos-encaminhadores> <nome-do-fna> <dll>...");
            return 2;
        }
        string xnaDir = args[0], fnaName = args[1];
        var map = BuildForwardMap(xnaDir, fnaName);
        if (map.Count == 0)
        {
            Console.Error.WriteLine($"ERRO: nenhum encaminhador para {fnaName} em {xnaDir}");
            return 1;
        }
        int rc = 0;
        foreach (var dll in args.Skip(2))
            if (!Rewrite(dll, fnaName, map)) rc = 1;
        return rc;
    }

    // Nome completo do tipo encaminhado -> assembly Microsoft.Xna.Framework* que o exporta.
    static Dictionary<string, AssemblyNameReference> BuildForwardMap(string dir, string fnaName)
    {
        var map = new Dictionary<string, AssemblyNameReference>();
        foreach (var path in Directory.GetFiles(dir, "*.dll"))
        {
            using var m = ModuleDefinition.ReadModule(path);
            var asm = m.Assembly.Name;
            foreach (var t in m.ExportedTypes)
            {
                if (!t.IsForwarder || t.DeclaringType != null) continue;
                if (t.Scope is AssemblyNameReference s && s.Name == fnaName)
                    map[t.FullName] = new AssemblyNameReference(asm.Name, asm.Version) { PublicKeyToken = asm.PublicKeyToken, Culture = asm.Culture };
            }
        }
        return map;
    }

    static bool Rewrite(string dll, string fnaName, Dictionary<string, AssemblyNameReference> map)
    {
        var bytes = File.ReadAllBytes(dll);
        string pdb = Path.ChangeExtension(dll, ".pdb");
        bool hasPdb = File.Exists(pdb);
        var rp = new ReaderParameters { ReadSymbols = hasPdb };
        if (hasPdb) rp.SymbolStream = new MemoryStream(File.ReadAllBytes(pdb));
        using var module = ModuleDefinition.ReadModule(new MemoryStream(bytes), rp);

        var fnaRef = module.AssemblyReferences.FirstOrDefault(r => r.Name == fnaName);
        if (fnaRef == null) { Console.WriteLine($"{Path.GetFileName(dll)}: sem referência a {fnaName}"); return true; }

        var used = new Dictionary<string, AssemblyNameReference>();
        var missing = new List<string>();
        int changed = 0;
        foreach (var tr in module.GetTypeReferences())
        {
            if (tr.DeclaringType != null || tr.Scope is not AssemblyNameReference s || s.Name != fnaName) continue;
            if (!map.TryGetValue(tr.FullName, out var target)) { missing.Add(tr.FullName); continue; }
            if (!used.TryGetValue(target.Name, out var local))
            {
                local = module.AssemblyReferences.FirstOrDefault(r => r.Name == target.Name);
                if (local == null) { local = target; module.AssemblyReferences.Add(local); }
                used[target.Name] = local;
            }
            tr.Scope = local;
            changed++;
        }
        if (missing.Count > 0)
        {
            foreach (var n in missing) Console.Error.WriteLine($"ERRO: {Path.GetFileName(dll)}: {n} não tem encaminhador em Microsoft.Xna.Framework*");
            return false;
        }
        module.AssemblyReferences.Remove(fnaRef);
        var wp = new WriterParameters { WriteSymbols = hasPdb };
        if (hasPdb) wp.SymbolWriterProvider = new Mono.Cecil.Cil.PortablePdbWriterProvider();
        module.Write(dll, wp);
        Console.WriteLine($"{Path.GetFileName(dll)}: {changed} tipo(s) de {fnaName} -> {string.Join(", ", used.Keys.OrderBy(k => k))}");
        return true;
    }
}
