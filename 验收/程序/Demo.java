import java.sql.*;

public class Demo {
    static Connection connect() throws SQLException {
        Connection c = DriverManager.getConnection(
            "jdbc:opengauss://127.0.0.1:15432/tpch_lab?sslmode=disable",
            System.getenv("LAB_USER"), System.getenv("LAB_JDBC_PASSWORD"));
        try (Statement st = c.createStatement()) {
            st.execute("SET search_path TO " + System.getenv("LAB_SCHEMA"));
            st.execute("SET statement_timeout='6s'");
        }
        return c;
    }

    static String scalar(Connection c, String sql) throws SQLException {
        try (Statement q=c.createStatement(); ResultSet rs=q.executeQuery(sql)) {
            if (!rs.next()) throw new SQLException("No row");
            return rs.getString(1);
        }
    }

    // 实验三、四：用参数绑定写入，同一连接回读，再由另一个连接检查。
    static void write(Connection c, String sql, Object... args) throws SQLException {
        try (PreparedStatement statement=c.prepareStatement(sql)) {
            for (int i=0; i<args.length; i++) statement.setObject(i+1,args[i]);
            if (statement.executeUpdate()!=1) throw new SQLException("Expected one row");
        }
    }
    static void show(Connection a,Connection b,String stage) throws SQLException {
        String sql="SELECT rtrim(r_name) FROM region_copy WHERE r_regionkey=910001";
        String read="SELECT coalesce(("+sql+"),'-')";
        System.out.printf("%-23s  %-10s  %-10s%n",stage,scalar(a,read),scalar(b,read));
    }
    static void crud(Connection a,Connection b) throws SQLException {
        String insert="INSERT INTO region_copy(r_regionkey,r_name) VALUES(?,?)";
        String update="UPDATE region_copy SET r_name=? WHERE r_regionkey=?";
        int id=910001;
        System.out.println(insert+";");
        System.out.println(update+";");
        System.out.println("DELETE FROM region_copy WHERE r_regionkey=?;\n");
        System.out.printf("%-23s  %-10s  %-10s%n","key = 910001","A","B");
        a.setAutoCommit(false);
        try {
            show(a,b,"initial");
            write(a,insert,id,"LAB");
            show(a,b,"A insert");
            write(a,update,"UPDATED",id);
            show(a,b,"A update");
            a.commit();
            show(a,b,"A commit");
            try {
                write(a,insert,id,"DUP");
                throw new SQLException("Expected duplicate key");
            } catch(SQLException e) {
                a.rollback();
                if(!"23505".equals(e.getSQLState())) throw e;
                System.out.println("duplicate key rejected   SQLSTATE="+e.getSQLState());
            }
            show(a,b,"after rollback");
            write(a,"DELETE FROM region_copy WHERE r_regionkey=?",id);
            a.commit();
            show(a,b,"A delete + commit");
        } finally { a.rollback(); }
    }

    // 实验七：两种隔离级别使用相同的键、起点、查询和提交顺序。
    static void isolation(Connection a, Connection b) throws SQLException {
        String key=" WHERE ps_partkey=2022 AND ps_suppkey=1526";
        String read="SELECT ps_availqty FROM ps"+key;
        System.out.println(read+";");
        System.out.println("B: UPDATE ps SET ps_availqty=6"+key+";");
        System.out.println("B: COMMIT;\n");
        System.out.println("同一条记录         A 首读    B 提交后 A 重读    A 开新事务再读");
        for(String level : new String[]{"READ COMMITTED","REPEATABLE READ"}) {
            try(Statement x=a.createStatement(); Statement y=b.createStatement()){
                y.executeUpdate("UPDATE ps SET ps_availqty=1"+key);
                x.execute("START TRANSACTION ISOLATION LEVEL "+level);
                String actual=scalar(a,"SHOW transaction_isolation");
                String before=scalar(a,read);
                y.execute("START TRANSACTION ISOLATION LEVEL "+level);
                y.executeUpdate("UPDATE ps SET ps_availqty=6"+key);
                y.execute("COMMIT");
                String inside=scalar(a,read);
                x.execute("COMMIT");
                String after=scalar(a,read);
                System.out.printf("%-19s   %s             %s                 %s%n",
                                  actual,before,inside,after);
            }
        }
    }
    public static void main(String[] args) throws Exception {
        Class.forName("org.opengauss.Driver");
        try(Connection a=connect();Connection b=connect()){
            System.out.printf("Java %s    org.opengauss.Driver    %s    A / B 独立连接%n%n",
                 System.getProperty("java.version"),a.getCatalog());
            if (args[0].equals("2")) crud(a,b); else isolation(a,b);
        }
    }
}
