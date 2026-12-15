using System.IO.Compression;
using CivVIAccessInstaller.Core;

static void Check(bool ok, string message)
{
    if (!ok) throw new Exception(message);
}

var root = Directory.CreateTempSubdirectory("CAI-package-");
try
{
    var sql = UserText.ReadPackage(AppContext.BaseDirectory);
    Check(sql.Contains("Čeština") && sql.Contains("'cs_CZ','en_US',90"), "Invalid Czech registration");
    if (args.Length > 0)
    {
        var extracted = Path.Combine(root.FullName, "release");
        ZipFile.ExtractToDirectory(args[0], extracted);
        Check(UserText.ReadPackage(extracted) == sql, "Packaged language SQL differs");
        Check(File.Exists(Path.Combine(extracted, "Mods", GameLayout.ModFolderName, "CivViAccess.modinfo")), "Missing mod");
        Check(File.Exists(Path.Combine(extracted, "Base", "Binaries", "Win64Steam", "LightFX.dll")), "Missing runtime");
        Check(!Directory.Exists(Path.Combine(extracted, "Optional")), "Obsolete optional payload");
    }

    foreach (var epic in new[] { false, true })
    {
        var game = root.CreateSubdirectory(epic ? "Epic" : "Steam");
        var binary = game.CreateSubdirectory(epic ? "Base/Binaries/Win64EOS" : "Base/Binaries/Win64Steam");
        File.WriteAllText(Path.Combine(binary.FullName, "CivilizationVI.exe"), "");
        var documents = root.CreateSubdirectory("OneDrive/Documents").FullName;
        var layout = new GameLayout(game.FullName, documents);
        var user = Path.Combine(documents, "My Games", "Sid Meier's Civilization VI" + (epic ? " (Epic)" : ""));
        Check(layout.ModDirectory == Path.Combine(user, "Mods", GameLayout.ModFolderName), "Wrong Mods path");
        var path = layout.LanguagePath;
        Check(path == Path.Combine(user, "Text", GameLayout.LanguageFile), "Wrong Text path");
        var owned = UserText.Install(path, sql, null);
        Check(File.ReadAllText(path) == sql, "Fresh install failed");
        owned = UserText.Install(path, sql, owned);
        Check(File.ReadAllText(path) == sql, "Duplicate registration");
        UserText.Remove(path, owned);
        Check(!File.Exists(path), "Owned file remained");

        const string original = "\uFEFF-- Français\r\n-- Existing translation";
        File.WriteAllText(path, original);
        var before = File.ReadAllBytes(path);
        owned = UserText.Install(path, sql, null);
        Check(File.ReadAllText(path).Contains(sql), "Missing appended SQL");
        File.AppendAllText(path, "\r\n-- Later change");
        owned = UserText.Install(path, sql + "-- Updated\n", owned);
        Check(File.ReadAllText(path).Contains("-- Updated"), "Update failed");
        UserText.Remove(path, owned);
        Check(File.ReadAllBytes(path).SequenceEqual(before.Concat("\r\n-- Later change"u8.ToArray())), "Other SQL changed");

        File.WriteAllText(path, sql);
        Check(UserText.Install(path, sql, null) == null, "Claimed a manual installation");
        File.WriteAllText(path, sql.Replace("Čeština", "Custom"));
        UserText.Remove(path, sql);
        Check(File.ReadAllText(path).Contains("Custom"), "Edited registration lost");
    }
    Console.WriteLine("Steam and Epic user folder checks passed.");
}
finally
{
    root.Delete(recursive: true);
}
