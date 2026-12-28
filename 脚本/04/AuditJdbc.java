import java.sql.*;

public class AuditJdbc {
    static void write(Connection c, String sql, int key) throws SQLException {
        try (PreparedStatement p=c.prepareStatement(sql)) {
            p.setInt(1,key);
            if (p.executeUpdate()!=1) throw new SQLException("unexpected row count");
        }
    }
    static int count(Connection c,int key) throws SQLException {
        try (PreparedStatement p=c.prepareStatement(
                "SELECT count(*) FROM region_copy WHERE r_regionkey=?")) {
            p.setInt(1,key);
            try (ResultSet r=p.executeQuery()) {
                r.next();
                return r.getInt(1);
            }
        }
    }
    static void check(Connection a,Connection b,int expectedA,int expectedB,String title) throws SQLException {
        int i=count(a,910001), j=count(b,910001);
        System.out.printf("%-25s  %d  %d%n",title,i,j);
        if (i!=expectedA || j!=expectedB) throw new SQLException("unexpected visibility");
    }
    public static void main(String[] args) throws Exception {
        Class.forName("org.opengauss.Driver");
        String url="jdbc:opengauss://127.0.0.1:15432/tpch_lab?sslmode=disable";
        String user=System.getenv("LAB_USER"), pass=System.getenv("LAB_JDBC_PASSWORD");
        String insert="INSERT INTO region_copy VALUES (?, 'AUDIT', NULL)";
        try (Connection a=DriverManager.getConnection(url,user,pass);
             Connection b=DriverManager.getConnection(url,user,pass)){
            for(Connection c:new Connection[]{a,b}){
                try(Statement q=c.createStatement()){
                    q.execute("SET search_path TO tpch_probe_1227");
                }
            }
            a.setAutoCommit(false);
            b.setAutoCommit(true);
            System.out.printf("JDBC  %s  region_copy  key=910001%n",a.getCatalog());
            System.out.printf("%-25s  A  B%n","stage");
            check(a,b,0,0,"initial");
            write(a,insert,910001);
            check(a,b,1,0,"A inserted");
            a.commit();
            check(a,b,1,1,"A committed");
            write(a,"DELETE FROM region_copy WHERE r_regionkey=?",910001);
            a.commit();
            check(a,b,0,0,"A deleted and committed");
            try {
                write(a,insert,910001);
                check(a,b,1,0,"A reinserted");
                write(a,insert,910001);
                throw new SQLException("duplicate not rejected");
            } catch(SQLException ex) {
                a.rollback();
                if (!"23505".equals(ex.getSQLState())) throw ex;
                System.out.println("duplicate key: SQLSTATE="+ex.getSQLState());
            }
            check(a,b,0,0,"A rolled back");
            a.rollback();
        }
    }
}
