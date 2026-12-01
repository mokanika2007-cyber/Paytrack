require('dotenv').config();
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
(async () => {
  const db = await mysql.createConnection({host:process.env.DB_HOST,port:process.env.DB_PORT||3306,user:process.env.DB_USER,password:process.env.DB_PASSWORD,database:process.env.DB_NAME||'payroll_attendance'});
  const admin = await bcrypt.hash('Admin@123', 10);
  const employee = await bcrypt.hash('Employee@123', 10);
  await db.execute("UPDATE Employee SET password_hash=? WHERE email='admin@company.com'",[admin]);
  await db.execute("UPDATE Employee SET password_hash=? WHERE email<>'admin@company.com'",[employee]);
  await db.end();
  console.log('Demo credentials configured: admin@company.com / Admin@123; employee moksha@company.com / Employee@123');
})().catch(e=>{console.error(e.message);process.exit(1)});
