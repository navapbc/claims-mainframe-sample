namespace ClaimsWeb.Services;

// Where the mainframe datasets are. In production this folder is the landing area for the file
// transfer to and from z/OS. Here it is the work folder that run/run_daily.sh uses.
public class DatasetStore
{
    private const string Prefix = "CLAIMS.PROD.";

    public DatasetStore(IConfiguration configuration, IWebHostEnvironment environment)
    {
        var configured = configuration["Mainframe:DatasetFolder"] ?? "../../work";
        Folder = Path.GetFullPath(configured, environment.ContentRootPath);
    }

    public string Folder { get; }

    public string PathOf(string dataset) => Path.Combine(Folder, Prefix + dataset);

    public bool Exists(string dataset) => File.Exists(PathOf(dataset));

    public IEnumerable<string> ReadRecords(string dataset) =>
        Exists(dataset)
            ? File.ReadAllLines(PathOf(dataset)).Where(line => !string.IsNullOrWhiteSpace(line))
            : [];
}
