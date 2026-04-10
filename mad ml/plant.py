import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader, Dataset
from torch.optim.lr_scheduler import ReduceLROnPlateau
from torchvision import transforms, models
from PIL import Image
import os
import random
import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
from tqdm import tqdm
import warnings
warnings.filterwarnings('ignore')

# -----------------------
# Configuration
# -----------------------
CONFIG = {
    'dataset_dir': r"/Users/aniketkumar/Desktop/mad ml/PlantVillage",
    'disease_info_csv': r"/Users/aniketkumar/Desktop/mad ml/plant_disease_info.csv",
    'test_image_path': r"/Users/aniketkumar/Desktop/mad ml/PlantVillage/Potato___Late_blight/1c207156-339d-4ec9-9153-9edb3bc95b5f___RS_LB 4833.JPG",
    'batch_size': 64,
    'image_size': 224,
    'epochs': 20,
    'learning_rate': 0.001,
    'confidence_threshold': 0.70,
    'num_workers': 4,
    'early_stopping_patience': 10,
    'use_mixed_precision': True,
    'use_transfer_learning': True,
    'seed': 42
}

# Set seeds for reproducibility
def set_seed(seed):
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    torch.cuda.manual_seed_all(seed)
    torch.backends.cudnn.deterministic = True
    torch.backends.cudnn.benchmark = False

# Load Disease Info
def load_disease_info(csv_path):
    try:
        df = pd.read_csv(csv_path)
        disease_dict = {}
        for _, row in df.iterrows():
            disease_dict[row['disease_class']] = {
                'name': row['disease_name'],
                'remedy': row['remedy'],
                'prevention': row['prevention']
            }
        print(f"Loaded {len(disease_dict)} disease classes from CSV")
        return disease_dict
    except FileNotFoundError:
        print("CSV not found. Creating template...")
        sample = pd.DataFrame({
            'disease_class': ['Tomato_healthy', 'Tomato_Late_blight'],
            'disease_name': ['Tomato - Healthy', 'Tomato - Late Blight'],
            'remedy': ['No treatment needed', 'Apply Metalaxyl immediately'],
            'prevention': ['Regular care', 'Resistant varieties']
        })
        sample.to_csv('disease_info_template.csv', index=False)
        return {}

# Get Classes
def get_classes(dataset_dir):
    classes = sorted([d for d in os.listdir(dataset_dir) 
                     if os.path.isdir(os.path.join(dataset_dir, d)) and not d.startswith('.')])
    class_to_idx = {cls: i for i, cls in enumerate(classes)}
    idx_to_class = {i: cls for cls, i in class_to_idx.items()}
    print(f"Found {len(classes)} classes")
    return classes, class_to_idx, idx_to_class

# Optimized Data Loading
def load_images_optimized(class_name, dataset_dir, class_to_idx, split_ratio=0.8):
    folder = os.path.join(dataset_dir, class_name)
    valid_exts = ('.jpg', '.jpeg', '.png', '.JPG', '.JPEG', '.PNG')
    files = [os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(valid_exts)]
    
    if len(files) == 0:
        print(f"⚠️ Warning: No images found in {class_name}")
        return [], []
    
    random.shuffle(files)
    split = int(len(files) * split_ratio)
    label = class_to_idx[class_name]
    return [(f, label) for f in files[:split]], [(f, label) for f in files[split:]]

# Enhanced Dataset
class PlantDataset(Dataset):
    def __init__(self, file_list, transform=None):
        self.file_list = file_list
        self.transform = transform
    
    def __len__(self):
        return len(self.file_list)
    
    def __getitem__(self, idx):
        path, label = self.file_list[idx]
        
        try:
            img = Image.open(path).convert("RGB")
            if self.transform:
                img = self.transform(img)
            return img, label
        except Exception as e:
            print(f"Error loading {path}: {e}")
            return self.__getitem__(random.randint(0, len(self.file_list)-1))

# Model Architecture
class PlantDiseaseCNN(nn.Module):
    def __init__(self, num_classes):
        super().__init__()
        self.features = nn.Sequential(
            nn.Conv2d(3, 64, 3, padding=1), nn.BatchNorm2d(64), nn.ReLU(), nn.MaxPool2d(2),
            nn.Conv2d(64, 128, 3, padding=1), nn.BatchNorm2d(128), nn.ReLU(), nn.MaxPool2d(2),
            nn.Conv2d(128, 256, 3, padding=1), nn.BatchNorm2d(256), nn.ReLU(), nn.MaxPool2d(2),
            nn.Conv2d(256, 512, 3, padding=1), nn.BatchNorm2d(512), nn.ReLU(), nn.MaxPool2d(2),
        )
        self.adaptive_pool = nn.AdaptiveAvgPool2d((1, 1))
        self.classifier = nn.Sequential(
            nn.Flatten(),
            nn.Linear(512, 512), nn.ReLU(), nn.Dropout(0.5),
            nn.Linear(512, 256), nn.ReLU(), nn.Dropout(0.3),
            nn.Linear(256, num_classes)
        )
    
    def forward(self, x):
        x = self.features(x)
        x = self.adaptive_pool(x)
        return self.classifier(x)

def get_transfer_learning_model(num_classes):
    model = models.resnet18(pretrained=True)
    for param in list(model.parameters())[:-20]:
        param.requires_grad = False
    num_ftrs = model.fc.in_features
    model.fc = nn.Sequential(
        nn.Linear(num_ftrs, 512), nn.ReLU(), nn.Dropout(0.5),
        nn.Linear(512, num_classes)
    )
    return model

# Early Stopping
class EarlyStopping:
    def __init__(self, patience=10, min_delta=0):
        self.patience = patience
        self.min_delta = min_delta
        self.counter = 0
        self.best_score = None
        self.early_stop = False
    
    def __call__(self, val_acc):
        if self.best_score is None:
            self.best_score = val_acc
        elif val_acc < self.best_score + self.min_delta:
            self.counter += 1
            if self.counter >= self.patience:
                self.early_stop = True
        else:
            self.best_score = val_acc
            self.counter = 0

# Training Functions
def train_one_epoch(model, loader, criterion, optimizer, device, scaler):
    model.train()
    running_loss = 0.0
    correct = 0
    total = 0
    
    pbar = tqdm(loader, desc="Training")
    for images, labels in pbar:
        images, labels = images.to(device, non_blocking=True), labels.to(device, non_blocking=True)
        
        optimizer.zero_grad(set_to_none=True)
        
        if scaler is not None:
            with torch.cuda.amp.autocast():
                outputs = model(images)
                loss = criterion(outputs, labels)
            scaler.scale(loss).backward()
            scaler.step(optimizer)
            scaler.update()
        else:
            outputs = model(images)
            loss = criterion(outputs, labels)
            loss.backward()
            optimizer.step()
        
        running_loss += loss.item()
        _, pred = outputs.max(1)
        total += labels.size(0)
        correct += pred.eq(labels).sum().item()
        
        pbar.set_postfix({'loss': f'{running_loss/len(loader):.4f}', 
                         'acc': f'{100.*correct/total:.2f}%'})
    
    return running_loss / len(loader), 100. * correct / total

@torch.no_grad()
def validate(model, loader, device):
    model.eval()
    correct = 0
    total = 0
    
    for images, labels in tqdm(loader, desc="Validation"):
        images, labels = images.to(device, non_blocking=True), labels.to(device, non_blocking=True)
        outputs = model(images)
        _, pred = outputs.max(1)
        total += labels.size(0)
        correct += pred.eq(labels).sum().item()
    
    return 100. * correct / total

@torch.no_grad()
def predict_and_display(image_path, model, transform, device, idx_to_class, DISEASE_INFO, CONFIG, classes):
    model.eval()
    img = Image.open(image_path).convert("RGB")
    img_tensor = transform(img).unsqueeze(0).to(device)
    outputs = model(img_tensor)
    probs = torch.softmax(outputs, dim=1)[0]
    conf, pred = torch.max(probs, 0)
    
    predicted_class = idx_to_class[pred.item()]
    confidence = conf.item() * 100
    
    disease_data = DISEASE_INFO.get(predicted_class, {
        'name': predicted_class,
        'remedy': 'Information not available',
        'prevention': 'Information not available'
    })
    
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(14, 6))
    ax1.imshow(img)
    ax1.axis('off')
    ax1.set_title(f"{disease_data['name']}\nConfidence: {confidence:.2f}%", 
                  fontsize=14, fontweight='bold')
    
    top5_probs, top5_idx = torch.topk(probs, min(5, len(classes)))
    top5_classes = [idx_to_class[i.item()] for i in top5_idx]
    top5_confs = [p.item() * 100 for p in top5_probs]
    
    ax2.barh(range(len(top5_classes)), top5_confs)
    ax2.set_yticks(range(len(top5_classes)))
    ax2.set_yticklabels(top5_classes)
    ax2.set_xlabel('Confidence (%)')
    ax2.set_title('Top 5 Predictions')
    ax2.invert_yaxis()
    
    plt.tight_layout()
    plt.savefig('prediction_result.jpg', dpi=150, bbox_inches='tight')
    plt.show()
    
    print("\n" + "="*70)
    print("PLANT DISEASE DETECTION RESULT")
    print("="*70)
    print(f"Disease Class: {predicted_class}")
    print(f"Disease Name: {disease_data['name']}")
    print(f"Confidence: {confidence:.2f}%")
    print(f"Status: {'High Confidence' if confidence >= CONFIG['confidence_threshold']*100 else 'Low Confidence'}")
    print(f"\nREMEDY:\n{disease_data['remedy']}")
    print(f"\nPREVENTION:\n{disease_data['prevention']}")
    print("="*70)
    
    return {
        'class': predicted_class,
        'name': disease_data['name'],
        'confidence': confidence,
        'remedy': disease_data['remedy'],
        'prevention': disease_data['prevention']
    }

# ✅ MAIN EXECUTION BLOCK
if __name__ == '__main__':
    # Set seed
    set_seed(CONFIG['seed'])
    
    # Load disease info
    DISEASE_INFO = load_disease_info(CONFIG['disease_info_csv'])
    
    # Get classes
    classes, class_to_idx, idx_to_class = get_classes(CONFIG['dataset_dir'])
    
    # Load dataset
    print("Loading dataset...")
    train_files, val_files = [], []
    for cls in tqdm(classes, desc="Loading classes"):
        t, v = load_images_optimized(cls, CONFIG['dataset_dir'], class_to_idx)
        train_files += t
        val_files += v
    
    print(f"Train: {len(train_files)} | Val: {len(val_files)}")
    
    # Transforms
    train_transform = transforms.Compose([
        transforms.Resize((CONFIG['image_size'], CONFIG['image_size'])),
        transforms.RandomHorizontalFlip(p=0.5),
        transforms.RandomVerticalFlip(p=0.3),
        transforms.RandomRotation(30),
        transforms.ColorJitter(brightness=0.3, contrast=0.3, saturation=0.3, hue=0.1),
        transforms.RandomAffine(degrees=0, translate=(0.1, 0.1)),
        transforms.ToTensor(),
        transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225]),
        transforms.RandomErasing(p=0.3)
    ])
    
    val_transform = transforms.Compose([
        transforms.Resize((CONFIG['image_size'], CONFIG['image_size'])),
        transforms.ToTensor(),
        transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225])
    ])
    
    # DataLoaders
    train_loader = DataLoader(
        PlantDataset(train_files, train_transform), 
        batch_size=CONFIG['batch_size'], 
        shuffle=True, 
        num_workers=CONFIG['num_workers'],
        pin_memory=True,
        persistent_workers=True if CONFIG['num_workers'] > 0 else False
    )
    
    val_loader = DataLoader(
        PlantDataset(val_files, val_transform), 
        batch_size=CONFIG['batch_size'], 
        shuffle=False, 
        num_workers=CONFIG['num_workers'],
        pin_memory=True,
        persistent_workers=True if CONFIG['num_workers'] > 0 else False
    )
    
    # Device and Model
    device = torch.device("cuda" if torch.cuda.is_available() else 
                          "mps" if torch.backends.mps.is_available() else "cpu")
    print(f"Device: {device}")
    
    if CONFIG['use_transfer_learning']:
        print("Using Transfer Learning (ResNet18)")
        model = get_transfer_learning_model(len(classes)).to(device)
    else:
        print("Using Custom CNN")
        model = PlantDiseaseCNN(len(classes)).to(device)
    
    # Training setup
    criterion = nn.CrossEntropyLoss(label_smoothing=0.1)
    optimizer = optim.AdamW(model.parameters(), lr=CONFIG['learning_rate'], weight_decay=1e-4)
    scheduler = ReduceLROnPlateau(optimizer, mode='max', factor=0.5, patience=5)
    scaler = torch.cuda.amp.GradScaler() if CONFIG['use_mixed_precision'] and device.type == 'cuda' else None
    
    # Training loop
    print("\nTraining started...")
    best_acc = 0.0
    history = {'train_loss': [], 'train_acc': [], 'val_acc': []}
    early_stopping = EarlyStopping(patience=CONFIG['early_stopping_patience'])
    
    for epoch in range(CONFIG['epochs']):
        print(f"\nEpoch {epoch+1}/{CONFIG['epochs']}")
        
        current_lr = optimizer.param_groups[0]['lr']
        print(f"🔧 Current LR: {current_lr:.6f}")
        
        train_loss, train_acc = train_one_epoch(model, train_loader, criterion, optimizer, device, scaler)
        val_acc = validate(model, val_loader, device)
        
        old_lr = optimizer.param_groups[0]['lr']
        scheduler.step(val_acc)
        new_lr = optimizer.param_groups[0]['lr']
        
        if old_lr != new_lr:
            print(f"Learning Rate reduced: {old_lr:.6f} → {new_lr:.6f}")
        
        history['train_loss'].append(train_loss)
        history['train_acc'].append(train_acc)
        history['val_acc'].append(val_acc)
        
        print(f"Train Acc: {train_acc:.2f}% | Val Acc: {val_acc:.2f}% | Loss: {train_loss:.4f}")
        
        if val_acc > best_acc:
            best_acc = val_acc
            torch.save({
                'epoch': epoch,
                'model_state_dict': model.state_dict(),
                'optimizer_state_dict': optimizer.state_dict(),
                'best_acc': best_acc,
                'config': CONFIG
            }, "best_model.pth")
            print(f"Best model saved! Val Acc: {val_acc:.2f}%")
        
        early_stopping(val_acc)
        if early_stopping.early_stop:
            print("Early stopping triggered")
            break
    
    print(f"\nTraining complete! Best accuracy: {best_acc:.2f}%")
    
    # Plot
    plt.figure(figsize=(12, 4))
    plt.subplot(1, 2, 1)
    plt.plot(history['train_loss'])
    plt.title('Training Loss')
    plt.xlabel('Epoch')
    plt.ylabel('Loss')
    
    plt.subplot(1, 2, 2)
    plt.plot(history['train_acc'], label='Train')
    plt.plot(history['val_acc'], label='Validation')
    plt.title('Accuracy')
    plt.xlabel('Epoch')
    plt.ylabel('Accuracy (%)')
    plt.legend()
    plt.tight_layout()
    plt.savefig('training_history.png')
    plt.show()
    
    # Prediction
    print("\nTesting prediction...")
    checkpoint = torch.load("best_model.pth", map_location=device)
    model.load_state_dict(checkpoint['model_state_dict'])
    
    try:
        result = predict_and_display(CONFIG['test_image_path'], model, val_transform, 
                                    device, idx_to_class, DISEASE_INFO, CONFIG, classes)
    except Exception as e:
        print(f"Error: {e}")
