import java.nio.file.Path;
import net.sf.jasperreports.engine.JasperCompileManager;

class CompilarFactura {
    public static void main(String[] args) throws Exception {
        Path informes = Path.of(args[0]);
        JasperCompileManager.compileReportToFile(
                informes.resolve("factura.jrxml").toString(),
                informes.resolve("factura.jasper").toString());
    }
}
