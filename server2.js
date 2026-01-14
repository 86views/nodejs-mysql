const express = require("express");
const dotenv = require("dotenv");
const mysql = require("mysql2");
const path = require("path");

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

const tableName = process.env.TABLE_NAME;

// Home route
app.get("/", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "index.html"));
});

// Fetch records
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

const port = process.env.PORT || 3000;
app.listen(port, () => {
  console.log(`🚀 Server running on port ${port}`);
});
