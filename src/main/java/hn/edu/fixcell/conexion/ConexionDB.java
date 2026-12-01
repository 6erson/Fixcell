/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package hn.edu.fixcell.conexion;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

/**
 *
 * @author Alexander
 */
public class ConexionDB {

    private static final String URL = System.getenv("FIXCELL_DB_URL");
    private static final String USER = System.getenv("FIXCELL_DB_USER");
    private static final String PASSWORD = System.getenv("FIXCELL_DB_PASSWORD");

    private ConexionDB() {
    }

    public static Connection getConexion() throws SQLException {
        try {
            Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("No se encontró el driver de SQL Server", e);
        }
        return DriverManager.getConnection(URL, USER, PASSWORD);
    }
}
