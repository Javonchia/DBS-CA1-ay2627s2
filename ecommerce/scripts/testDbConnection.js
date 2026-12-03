
require("dotenv").config();

const { Pool } = require("pg");

// Create a PostgreSQL connection pool
const pool = new Pool({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
});

// Test the database connection
async function testConnection() {
    try {
        const result = await pool.query(`
            SELECT
                current_database() AS database_name,
                current_user AS database_user,
                NOW() AS server_time
        `);

        console.log("=================================");
        console.log("DATABASE CONNECTION SUCCESSFUL!");
        console.log("=================================");
        console.log("Database:", result.rows[0].database_name);
        console.log("User:", result.rows[0].database_user);
        console.log("Server time:", result.rows[0].server_time);

    } catch (error) {
        console.error("DATABASE CONNECTION FAILED!");
        console.error(error.message);
        process.exitCode = 1;

    } finally {
        await pool.end();
    }
}

testConnection();
