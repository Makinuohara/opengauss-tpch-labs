import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public final class LabJdbc {
    private static final int TEST_REGION = 910001;

    public static void main(String[] args) throws Exception {
        Class.forName("org.opengauss.Driver");
        String url = System.getenv().getOrDefault("LAB_JDBC_URL",
                "jdbc:opengauss://127.0.0.1:15432/tpch_lab?sslmode=disable");
        String password = System.getenv("LAB_JDBC_PASSWORD");
        if (password == null || password.isEmpty()) {
            throw new IllegalArgumentException("Set LAB_JDBC_PASSWORD before running the experiment.");
        }
        try (Connection connection = DriverManager.getConnection(url, "tpch_jdbc", password)) {
            System.out.printf("Java %s | driver %s | database %s%n",
                    System.getProperty("java.version"),
                    DriverManager.getDriver(url).getClass().getName(),
                    connection.getCatalog());
            System.out.printf("QUERY  %s%n", readRegion(connection, 0));
            require(readRegion(connection, TEST_REGION) == null, "Test key must be absent before insert.");
            connection.setAutoCommit(false);
            try {
                executeChange(connection,
                        "INSERT INTO public.region(r_regionkey,r_name,r_comment) VALUES(?,?,?)",
                        TEST_REGION, "LAB JDBC REGION", "inserted by JDBC");
                requireRegion(connection, "INSERT", "LAB JDBC REGION");

                executeChange(connection, "UPDATE public.region SET r_name=?,r_comment=? WHERE r_regionkey=?",
                        "LAB JDBC UPDATED", "updated by JDBC", TEST_REGION);
                requireRegion(connection, "UPDATE", "LAB JDBC UPDATED");

                executeChange(connection, "DELETE FROM public.region WHERE r_regionkey=?", TEST_REGION);
                require(readRegion(connection, TEST_REGION) == null, "Test key is still visible after delete.");
                System.out.printf("DELETE key=%d | row absent%n", TEST_REGION);

                connection.commit();
            } catch (SQLException | RuntimeException e) {
                try {
                    connection.rollback();
                } catch (SQLException rollbackError) {
                    e.addSuppressed(rollbackError);
                }
                throw e;
            }
        }
        try (Connection verification = DriverManager.getConnection(url, "tpch_jdbc", password)) {
            require(readRegion(verification, TEST_REGION) == null, "Test key is visible from a new connection.");
            System.out.printf("COMMIT verified from a new connection | key=%d absent%n", TEST_REGION);
        }
    }

    private static String readRegion(Connection connection, int key) throws SQLException {
        try (PreparedStatement statement = connection.prepareStatement(
                "SELECT r_regionkey,r_name,r_comment FROM public.region WHERE r_regionkey=?")) {
            statement.setInt(1, key);
            try (ResultSet result = statement.executeQuery()) {
                if (!result.next()) {
                    return null;
                }
                return String.format("%d | %s | %s", result.getInt(1), result.getString(2).trim(),
                        result.getString(3));
            }
        }
    }

    private static void requireRegion(Connection connection, String operation, String expectedName)
            throws SQLException {
        String row = readRegion(connection, TEST_REGION);
        require(row != null && row.startsWith(TEST_REGION + " | " + expectedName + " | "),
                "Unexpected row after " + operation + ": " + row);
        System.out.printf("%s %s%n", operation, row);
    }

    private static void executeChange(Connection connection, String sql, Object... values) throws SQLException {
        try (PreparedStatement statement = connection.prepareStatement(sql)) {
            for (int index = 0; index < values.length; index++) {
                statement.setObject(index + 1, values[index]);
            }
            require(statement.executeUpdate() == 1, "Expected one affected row.");
        }
    }

    private static void require(boolean ok, String message) throws SQLException {
        if (!ok) {
            throw new SQLException(message);
        }
    }
}
