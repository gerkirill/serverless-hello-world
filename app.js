const express = require("express");
const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, PutCommand, ScanCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");
const { v4: uuidv4 } = require("uuid");

// Load environment variables from .env file if it exists (for local development)
// In production, environment variables are provided by Lambda
const path = require("path");
const fs = require("fs");
const envPath = path.join(__dirname, ".env");
if (fs.existsSync(envPath)) {
  require("dotenv").config({ path: envPath });
}

const app = express();
app.use(express.json());

// Initialize DynamoDB client
const client = new DynamoDBClient({ region: process.env.AWS_REGION || "us-east-1" });
const docClient = DynamoDBDocumentClient.from(client);
const TABLE_NAME = process.env.DYNAMODB_TABLE_NAME;

app.get("/", (req, res, next) => {
  return res.status(200).json({
    message: "Hello world! v6",
  });
});

app.get("/hello", (req, res, next) => {
  return res.status(200).json({
    message: "Hello from path!",
  });
});

// List all documents
app.get("/documents", async (req, res, next) => {
  try {
    const command = new ScanCommand({
      TableName: TABLE_NAME,
    });
    
    const response = await docClient.send(command);
    
    return res.status(200).json({
      documents: response.Items || [],
      count: response.Count || 0,
    });
  } catch (error) {
    console.error("Error listing documents:", error);
    return res.status(500).json({
      error: "Failed to list documents",
      message: error.message,
    });
  }
});

// Add a document
app.post("/documents", async (req, res, next) => {
  try {
    const id = uuidv4();
    const timestamp = new Date().toISOString();
    
    const document = {
      id,
      ...req.body,
      createdAt: timestamp,
      updatedAt: timestamp,
    };
    
    const command = new PutCommand({
      TableName: TABLE_NAME,
      Item: document,
    });
    
    await docClient.send(command);
    
    return res.status(201).json({
      message: "Document created successfully",
      document,
    });
  } catch (error) {
    console.error("Error adding document:", error);
    return res.status(500).json({
      error: "Failed to add document",
      message: error.message,
    });
  }
});

// Clear all documents
app.delete("/documents", async (req, res, next) => {
  try {
    // First, scan to get all items
    const scanCommand = new ScanCommand({
      TableName: TABLE_NAME,
    });
    
    const scanResponse = await docClient.send(scanCommand);
    const items = scanResponse.Items || [];
    
    if (items.length === 0) {
      return res.status(200).json({
        message: "No documents to delete",
        deletedCount: 0,
      });
    }
    
    // Delete each item
    const deletePromises = items.map(item => {
      const deleteCommand = new DeleteCommand({
        TableName: TABLE_NAME,
        Key: { id: item.id },
      });
      return docClient.send(deleteCommand);
    });
    
    await Promise.all(deletePromises);
    
    return res.status(200).json({
      message: "All documents deleted successfully",
      deletedCount: items.length,
    });
  } catch (error) {
    console.error("Error clearing documents:", error);
    return res.status(500).json({
      error: "Failed to clear documents",
      message: error.message,
    });
  }
});

app.use((req, res, next) => {
  return res.status(404).json({
    error: "Not Found",
  });
});

const port = process.env.PORT || 3000;
app.listen(port, () => {
  console.log(`Server is running on port ${port}`);
});