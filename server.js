const express = require("express");
const dotenv = require("dotenv");
const mysql = require("mysql2");
const path = require("path");
const { Server } = require("http");

dotenv.config();

const app = express();
app.use(express.static(path.join(__dirname, "public")));

// Connect to DB
const db = mysql.createConnection({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: process.env.DB_NAME,
  port: parseInt(process.env.DB_PORT, 10) || 3306
});

db.connect((err) => {
  if (err) {
    console.error("❌ DB connection failed:", err.message);
    process.exit(1);
  }
  console.log("✅ Connected to database!");
});

const tableName = process.env.TABLE || "users"; // Changed from TABLE_NAME to TABLE

// Home route
app.get("/", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "index.html"));
});

// Fetch records - FIXED: Changed backticks to parentheses
app.get(`/${tableName}`, (req, res) => {
  const query = `SELECT * FROM ??`;
  db.query(query, [tableName], (err, results) => {
    if (err) {
      console.error("❌ Query error:", err.message);
      return res.status(500).json({ error: err.message });
    }
    res.json(results);
  });
});

const PORT = process.env.PORT || 3000;
const HOST = '0.0.0.0'; // ADDED: Bind to all interfaces

// FIXED: Changed backticks to parentheses in console.log
app.listen(PORT, HOST, () => {
  console.log(`🚀 Server running on http://${HOST}:${PORT}`);
  console.log(`✅ Access at: http://localhost:${PORT}`);
});


// # The update the Server.js and also want to  check if link to my githun account