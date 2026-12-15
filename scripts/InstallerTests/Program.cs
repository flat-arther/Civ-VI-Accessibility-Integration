using CivVIAccessInstaller.Core;

static void Check(bool ok, string message)
{
    if (!ok) throw new Exception(message);
}

var root = Directory.CreateTempSubdirectory("CAI-languages-");
try
{
    var binary = root.CreateSubdirectory("Base/Binaries/Win64Steam");
    File.WriteAllText(Path.Combine(binary.FullName, "CivilizationVI.exe"), "");
    var layout = new GameLayout(root.FullName);
    var text = root.CreateSubdirectory("Base/Assets/Text");
    var path = Path.Combine(text.FullName, "LocalizationDatabase_Data.sql");
    var backup = path + ".cai-backup";
    const string sql = "INSERT INTO \"Languages\" VALUES('en_US','English',null,2,1);";
    UnofficialLanguages.Unregister(layout);
    foreach (var original in new[] { sql, "\uFEFF" + sql + "\r\n", sql + "\n-- Français\n" })
    {
        File.WriteAllText(path, original);
        var bytes = File.ReadAllBytes(path);
        Check(UnofficialLanguages.Register(layout), "First registration failed");
        Check(File.ReadAllBytes(backup).SequenceEqual(bytes), "Backup differs");
        var registered = File.ReadAllBytes(path);
        Check(File.ReadAllText(path).Contains("Čeština"), "Missing Czech label");
        Check(!UnofficialLanguages.Register(layout), "Repeated registration changed the file");
        Check(registered.SequenceEqual(File.ReadAllBytes(path)), "Registration duplicated");
        UnofficialLanguages.Unregister(layout);
        Check(bytes.SequenceEqual(File.ReadAllBytes(path)), "Uninstall changed original bytes");
        UnofficialLanguages.Register(layout);
        File.AppendAllText(path, "\n-- later edit");
        UnofficialLanguages.Unregister(layout);
        Check(File.ReadAllText(path).EndsWith("-- later edit"), "Later edit lost");
        File.Delete(backup);
    }

    foreach (var conflict in new[] { "-- other cs_CZ", "-- BEGIN CAI cs_CZ registration", "-- END CAI cs_CZ registration" })
    {
        File.WriteAllText(path, sql + "\n" + conflict);
        try { UnofficialLanguages.Register(layout); throw new Exception("Accepted conflict"); }
        catch (InvalidDataException) { }
        try { UnofficialLanguages.Unregister(layout); }
        catch (InvalidDataException) when (!conflict.Contains("other")) { }
        Check(File.ReadAllText(path) == sql + "\n" + conflict, "Changed conflicting file");
    }

    if (args.Length == 1)
    {
        File.Copy(args[0], path, true);
        Check(!UnofficialLanguages.Register(layout), "Existing test block unrecognized");
        UnofficialLanguages.Unregister(layout);
        Check(File.ReadAllBytes(path).SequenceEqual(File.ReadAllBytes(args[0] + ".cai-backup")),
            "Test installation did not match original backup");
    }
    Console.WriteLine("Unofficial language registration checks passed.");
}
finally
{
    root.Delete(recursive: true);
}
