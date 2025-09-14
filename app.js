const express = require("express")
const { Pool } = require("pg")
const app = express()

// Middleware
app.use(express.json())
app.use(express.static("public"))

// Database connection
const pool = new Pool({
  user: process.env.DB_USER || "appuser",
  host: process.env.DB_HOST || "postgres",
  database: process.env.DB_NAME || "taskdb",
  password: process.env.DB_PASSWORD || "apppassword",
  port: process.env.DB_PORT || 5432,
})

// Test database connection
pool.connect((err, client, release) => {
  if (err) {
    console.error("Error connecting to database:", err.stack)
  } else {
    console.log("Successfully connected to PostgreSQL database")
    release()
  }
})

// Initialize database table
async function initDatabase() {
  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS tasks (
        id SERIAL PRIMARY KEY,
        title VARCHAR(255) NOT NULL,
        description TEXT,
        completed BOOLEAN DEFAULT FALSE,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    `)
    console.log("Database table initialized")
  } catch (err) {
    console.error("Error initializing database:", err)
  }
}

// Routes
app.get("/", (req, res) => {
  res.send(`
    <html>
      <head>
        <title>Task Manager</title>
        <style>
          body { font-family: Arial, sans-serif; max-width: 800px; margin: 0 auto; padding: 20px; }
          .task { border: 1px solid #ddd; padding: 10px; margin: 10px 0; border-radius: 5px; }
          .completed { background-color: #f0f8f0; }
          button { padding: 5px 10px; margin: 5px; cursor: pointer; }
          input, textarea { width: 100%; padding: 8px; margin: 5px 0; }
        </style>
      </head>
      <body>
        <h1>Task Manager</h1>
        <div id="app">
          <h2>Add New Task</h2>
          <input type="text" id="title" placeholder="Task title" />
          <textarea id="description" placeholder="Task description"></textarea>
          <button onclick="addTask()">Add Task</button>
          
          <h2>Tasks</h2>
          <div id="tasks"></div>
        </div>
        
        <script>
          async function loadTasks() {
            const response = await fetch('/api/tasks');
            const tasks = await response.json();
            const tasksDiv = document.getElementById('tasks');
            tasksDiv.innerHTML = tasks.map(task => \`
              <div class="task \${task.completed ? 'completed' : ''}">
                <h3>\${task.title}</h3>
                <p>\${task.description}</p>
                <p><small>Created: \${new Date(task.created_at).toLocaleString()}</small></p>
                <button onclick="toggleTask(\${task.id}, \${!task.completed})">
                  \${task.completed ? 'Mark Incomplete' : 'Mark Complete'}
                </button>
                <button onclick="deleteTask(\${task.id})">Delete</button>
              </div>
            \`).join('');
          }
          
          async function addTask() {
            const title = document.getElementById('title').value;
            const description = document.getElementById('description').value;
            if (!title) return;
            
            await fetch('/api/tasks', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ title, description })
            });
            
            document.getElementById('title').value = '';
            document.getElementById('description').value = '';
            loadTasks();
          }
          
          async function toggleTask(id, completed) {
            await fetch(\`/api/tasks/\${id}\`, {
              method: 'PUT',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ completed })
            });
            loadTasks();
          }
          
          async function deleteTask(id) {
            await fetch(\`/api/tasks/\${id}\`, { method: 'DELETE' });
            loadTasks();
          }
          
          // Load tasks on page load
          loadTasks();
        </script>
      </body>
    </html>
  `)
})

// API Routes
app.get("/api/tasks", async (req, res) => {
  try {
    const result = await pool.query("SELECT * FROM tasks ORDER BY created_at DESC")
    res.json(result.rows)
  } catch (err) {
    console.error("Error fetching tasks:", err)
    res.status(500).json({ error: "Internal server error" })
  }
})

app.post("/api/tasks", async (req, res) => {
  try {
    const { title, description } = req.body
    const result = await pool.query("INSERT INTO tasks (title, description) VALUES ($1, $2) RETURNING *", [
      title,
      description,
    ])
    res.json(result.rows[0])
  } catch (err) {
    console.error("Error creating task:", err)
    res.status(500).json({ error: "Internal server error" })
  }
})

app.put("/api/tasks/:id", async (req, res) => {
  try {
    const { id } = req.params
    const { completed } = req.body
    const result = await pool.query("UPDATE tasks SET completed = $1 WHERE id = $2 RETURNING *", [completed, id])
    res.json(result.rows[0])
  } catch (err) {
    console.error("Error updating task:", err)
    res.status(500).json({ error: "Internal server error" })
  }
})

app.delete("/api/tasks/:id", async (req, res) => {
  try {
    const { id } = req.params
    await pool.query("DELETE FROM tasks WHERE id = $1", [id])
    res.json({ message: "Task deleted successfully" })
  } catch (err) {
    console.error("Error deleting task:", err)
    res.status(500).json({ error: "Internal server error" })
  }
})

// Health check endpoint
app.get("/health", (req, res) => {
  res.json({
    status: "healthy",
    timestamp: new Date().toISOString(),
    environment: process.env.NODE_ENV || "development",
  })
})

const PORT = process.env.PORT || 3000

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`)
  initDatabase()
})
