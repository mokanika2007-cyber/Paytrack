
require('dotenv').config();

const express = require('express');
const session = require('express-session');
const bcrypt = require('bcryptjs');
const path = require('path');

const db = require('./db');
const { requireAuth, requireHR } = require('./middleware');

const app = express();

// Railway proxy configuration
app.set('trust proxy', 1);

// VIEW ENGINE
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

// MIDDLEWARE
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

app.use(session({
    secret: process.env.SESSION_SECRET || 'change-this-secret',
    resave: false,
    saveUninitialized: false,
    cookie: {
        httpOnly: true,
        sameSite: 'lax',
        secure: process.env.NODE_ENV === 'production',
        maxAge: 8 * 60 * 60 * 1000
    }
}));

app.use((req, res, next) => {
    res.locals.user = req.session.user || null;
    res.locals.notice = req.session.notice || null;
    delete req.session.notice;
    next();
});

// HOME
app.get('/', (req, res) => {
    res.redirect(req.session.user ? '/dashboard' : '/login');
});

// LOGIN PAGE
app.get('/login', (req, res) => {
    res.render('login', { error: null });
});

// LOGIN
app.post('/login', async (req, res) => {
    try {
        const [rows] = await db.execute(
            `SELECT employee_id, employee_code, first_name,
             last_name, email, role, password_hash, is_active
             FROM employee WHERE email = ?`,
            [req.body.email]
        );

        const user = rows[0];

        if (
            !user ||
            Number(user.is_active) !== 1 ||
            !(await bcrypt.compare(
                req.body.password,
                user.password_hash
            ))
        ) {
            return res.status(401).render('login', {
                error: 'Invalid email or password.'
            });
        }

        req.session.regenerate((err) => {
            if (err) {
                console.error('Session regenerate error:', err);

                return res.status(500).render('error', {
                    message: 'Session error.'
                });
            }

            req.session.user = {
                id: user.employee_id,
                code: user.employee_code,
                name: `${user.first_name} ${user.last_name}`,
                email: user.email,
                role: user.role
            };

            req.session.save((saveError) => {
                if (saveError) {
                    console.error('Session save error:', saveError);

                    return res.status(500).render('error', {
                        message: 'Could not save login session.'
                    });
                }

                res.redirect('/dashboard');
            });
        });

    } catch (error) {
        console.error('Login error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// LOGOUT
app.post('/logout', (req, res) => {
    req.session.destroy((err) => {
        if (err) {
            console.error('Logout error:', err);
        }

        res.clearCookie('connect.sid');
        res.redirect('/login');
    });
});

// DASHBOARD
app.get('/dashboard', requireAuth, async (req, res) => {
    try {
        const user = req.session.user;
        let stats;
        let latest;

        if (user.role === 'HR_ADMIN') {
            const [[summary]] = await db.query(`
                SELECT
                (SELECT COUNT(*) FROM employee
                 WHERE is_active = 1) AS employees,

                (SELECT COUNT(*) FROM attendance
                 WHERE attendance_date = CURDATE())
                 AS attendance_today,

                (SELECT COUNT(*) FROM leave_record
                 WHERE status = 'PENDING') AS pending_leaves,

                (SELECT COALESCE(SUM(net_salary), 0)
                 FROM payroll
                 WHERE payroll_month =
                 DATE_FORMAT(CURDATE(), '%Y-%m-01'))
                 AS payroll_total
            `);

            const [records] = await db.query(`
                SELECT p.*, e.employee_code,
                CONCAT(e.first_name, ' ', e.last_name) AS employee
                FROM payroll p
                JOIN employee e ON p.employee_id = e.employee_id
                ORDER BY p.payroll_month DESC, p.payroll_id DESC
                LIMIT 8
            `);

            stats = summary;
            latest = records;

        } else {
            const [[summary]] = await db.execute(`
                SELECT
                (SELECT COUNT(*) FROM attendance
                 WHERE employee_id = ?
                 AND MONTH(attendance_date) = MONTH(CURDATE())
                 AND YEAR(attendance_date) = YEAR(CURDATE())
                 AND status IN ('PRESENT', 'LATE'))
                 AS days_present,

                (SELECT COUNT(*) FROM leave_record
                 WHERE employee_id = ?
                 AND status = 'PENDING') AS pending_leaves,

                (SELECT COALESCE(net_salary, 0) FROM payroll
                 WHERE employee_id = ?
                 ORDER BY payroll_month DESC LIMIT 1)
                 AS latest_salary
            `, [user.id, user.id, user.id]);

            const [records] = await db.execute(`
                SELECT * FROM payroll
                WHERE employee_id = ?
                ORDER BY payroll_month DESC LIMIT 3
            `, [user.id]);

            stats = summary;
            latest = records;
        }

        res.render('dashboard', { stats, latest });

    } catch (error) {
        console.error('Dashboard error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// EMPLOYEES
app.get('/employees', requireHR, async (req, res) => {
    try {
        const [employees] = await db.query(`
            SELECT e.*, s.basic_salary, s.allowances
            FROM employee e
            LEFT JOIN salary s
            ON e.employee_id = s.employee_id
            ORDER BY e.employee_id
        `);

        res.render('employees', { employees });

    } catch (error) {
        console.error('Employees error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// ADD EMPLOYEE
app.post('/employees', requireHR, async (req, res) => {
    let connection;

    try {
        connection = await db.getConnection();
        await connection.beginTransaction();

        const passwordHash = await bcrypt.hash(
            req.body.password || 'Employee@123',
            10
        );

        const [result] = await connection.execute(`
            INSERT INTO employee
            (employee_code, first_name, last_name, email,
             phone, department, designation, hire_date,
             role, password_hash)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
            req.body.employee_code,
            req.body.first_name,
            req.body.last_name,
            req.body.email,
            req.body.phone || null,
            req.body.department || null,
            req.body.designation || null,
            req.body.hire_date,
            req.body.role || 'EMPLOYEE',
            passwordHash
        ]);

        await connection.execute(`
            INSERT INTO salary
            (employee_id, basic_salary, allowances,
             overtime_hourly_rate, tax_rate, effective_from)
            VALUES (?, ?, ?, ?, ?, CURDATE())
        `, [
            result.insertId,
            Number(req.body.basic_salary),
            Number(req.body.allowances || 0),
            Number(req.body.overtime_hourly_rate || 0),
            Number(req.body.tax_rate || 0)
        ]);

        await connection.commit();

        req.session.notice = 'Employee created successfully.';
        res.redirect('/employees');

    } catch (error) {
        if (connection) await connection.rollback();

        console.error('Add employee error:', error);

        res.status(400).render('error', {
            message: error.message
        });

    } finally {
        if (connection) connection.release();
    }
});

// ATTENDANCE
app.get('/attendance', requireAuth, async (req, res) => {
    try {
        const isHR = req.session.user.role === 'HR_ADMIN';

        const [rows] = isHR
            ? await db.query(`
                SELECT a.*, e.employee_code,
                CONCAT(e.first_name, ' ', e.last_name) AS employee
                FROM attendance a
                JOIN employee e
                ON a.employee_id = e.employee_id
                ORDER BY a.attendance_date DESC LIMIT 300
            `)
            : await db.execute(`
                SELECT * FROM attendance
                WHERE employee_id = ?
                ORDER BY attendance_date DESC LIMIT 100
            `, [req.session.user.id]);

        res.render('attendance', { rows, isHR });

    } catch (error) {
        console.error('Attendance error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// ADD ATTENDANCE
app.post('/attendance', requireHR, async (req, res) => {
    try {
        await db.execute(`
            INSERT INTO attendance
            (employee_id, attendance_date, check_in,
             check_out, status, remarks)
            VALUES (?, ?, ?, ?, ?, ?)
        `, [
            req.body.employee_id,
            req.body.attendance_date,
            req.body.check_in || null,
            req.body.check_out || null,
            req.body.status,
            req.body.remarks || null
        ]);

        req.session.notice = 'Attendance saved.';
        res.redirect('/attendance');

    } catch (error) {
        console.error('Save attendance error:', error);

        res.status(400).render('error', {
            message: error.message
        });
    }
});

// LEAVES
app.get('/leaves', requireAuth, async (req, res) => {
    try {
        const isHR = req.session.user.role === 'HR_ADMIN';

        const [rows] = isHR
            ? await db.query(`
                SELECT l.*, e.employee_code,
                CONCAT(e.first_name, ' ', e.last_name) AS employee
                FROM leave_record l
                JOIN employee e
                ON l.employee_id = e.employee_id
                ORDER BY l.applied_at DESC
            `)
            : await db.execute(`
                SELECT * FROM leave_record
                WHERE employee_id = ?
                ORDER BY applied_at DESC
            `, [req.session.user.id]);

        res.render('leaves', { rows, isHR });

    } catch (error) {
        console.error('Leaves error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// APPLY FOR LEAVE
app.post('/leaves', requireAuth, async (req, res) => {
    try {
        await db.execute(`
            INSERT INTO leave_record
            (employee_id, leave_type, start_date, end_date, reason)
            VALUES (?, ?, ?, ?, ?)
        `, [
            req.session.user.id,
            req.body.leave_type,
            req.body.start_date,
            req.body.end_date,
            req.body.reason || null
        ]);

        req.session.notice = 'Leave request submitted.';
        res.redirect('/leaves');

    } catch (error) {
        console.error('Apply leave error:', error);

        res.status(400).render('error', {
            message: error.message
        });
    }
});

// REVIEW LEAVE
app.post('/leaves/:id/review', requireHR, async (req, res) => {
    try {
        const status = req.body.status;

        if (!['APPROVED', 'REJECTED'].includes(status)) {
            return res.status(400).render('error', {
                message: 'Invalid leave status.'
            });
        }

        await db.execute(`
            UPDATE leave_record
            SET status = ?, approved_by = ?, reviewed_at = NOW()
            WHERE leave_id = ? AND status = 'PENDING'
        `, [
            status,
            req.session.user.id,
            req.params.id
        ]);

        req.session.notice = 'Leave request reviewed.';
        res.redirect('/leaves');

    } catch (error) {
        console.error('Review leave error:', error);

        res.status(400).render('error', {
            message: error.message
        });
    }
});

// PAYROLL
app.get('/payroll', requireAuth, async (req, res) => {
    try {
        const isHR = req.session.user.role === 'HR_ADMIN';

        const [rows] = isHR
            ? await db.query(`
                SELECT p.*, e.employee_code,
                CONCAT(e.first_name, ' ', e.last_name) AS employee
                FROM payroll p
                JOIN employee e
                ON p.employee_id = e.employee_id
                ORDER BY p.payroll_month DESC
            `)
            : await db.execute(`
                SELECT * FROM payroll
                WHERE employee_id = ?
                ORDER BY payroll_month DESC
            `, [req.session.user.id]);

        res.render('payroll', { rows, isHR });

    } catch (error) {
        console.error('Payroll error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// PAYROLL GENERATION
app.post('/payroll/generate', requireHR, async (req, res) => {
    let connection;

    try {
        connection = await db.getConnection();
        await connection.beginTransaction();

        await connection.query(
            'CALL sp_generate_payroll(?, ?, ?)',
            [
                Number(req.body.employee_id),
                `${req.body.pay_month || req.body.payroll_month}-01`,
                req.session.user.id
            ]
        );

        await connection.commit();

        req.session.notice = 'Payroll generated successfully.';
        res.redirect('/payroll');

    } catch (error) {
        if (connection) await connection.rollback();

        console.error('Payroll generation error:', error);

        res.status(400).render('error', {
            message: error.message
        });

    } finally {
        if (connection) connection.release();
    }
});

// REPORTS
app.get('/reports', requireHR, async (req, res) => {
    try {
        const month = req.query.month ||
            new Date().toISOString().slice(0, 7);

        const [attendance] = await db.execute(`
            SELECT e.employee_code,
            CONCAT(e.first_name, ' ', e.last_name) AS employee,
            COALESCE(SUM(a.status = 'PRESENT'), 0) AS present_days,
            COALESCE(SUM(a.status = 'LATE'), 0) AS late_days,
            COALESCE(SUM(a.status = 'ABSENT'), 0) AS absent_days
            FROM employee e
            LEFT JOIN attendance a
            ON e.employee_id = a.employee_id
            AND DATE_FORMAT(a.attendance_date, '%Y-%m') = ?
            GROUP BY e.employee_id, e.employee_code,
                     e.first_name, e.last_name
            ORDER BY e.employee_code
        `, [month]);

        const [payroll] = await db.execute(`
            SELECT payroll_month,
            COUNT(*) AS employees_paid,
            SUM(gross_salary) AS gross_expenditure,
            SUM(tax_deduction) AS tax_collected,
            SUM(net_salary) AS net_payable
            FROM payroll
            WHERE DATE_FORMAT(payroll_month, '%Y-%m') = ?
            GROUP BY payroll_month
        `, [month]);

        res.render('reports', {
            attendance,
            payroll,
            month
        });

    } catch (error) {
        console.error('Reports error:', error);

        res.status(500).render('error', {
            message: error.message
        });
    }
});

// DATABASE HEALTH CHECK
app.get('/health', async (req, res) => {
    try {
        await db.query('SELECT 1');

        res.json({
            ok: true,
            database: 'connected'
        });

    } catch (error) {
        console.error('Health check error:', error);

        res.status(500).json({
            ok: false,
            error: error.message
        });
    }
});

// 404
app.use((req, res) => {
    res.status(404).render('error', {
        message: 'Page not found.'
    });
});

// GLOBAL ERROR HANDLER
app.use((err, req, res, next) => {
    console.error('Unhandled application error:', err);

    if (res.headersSent) {
        return next(err);
    }

    res.status(500).render('error', {
        message: 'Something went wrong. Please try again.'
    });
});

// START SERVER
const PORT = process.env.PORT || 3000;

app.listen(PORT, '0.0.0.0', () => {
    console.log(`Payroll & Attendance running on port ${PORT}`);
});
