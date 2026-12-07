import os
import re
import json
import shutil
import joblib
import numpy as np
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.tree import DecisionTreeClassifier
from sklearn.preprocessing import StandardScaler

SEED = 42
np.random.seed(SEED)

# Kamus normalisasi (Lexicon) dibaca otomatis dari file eksternal
KAMUS_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'kamus_normalisasi.json')
with open(KAMUS_PATH, 'r', encoding='utf-8') as f:
    NORMALISASI = json.load(f)

STOPWORDS_DAPUR = set(
    'secukupnya secukup sdm sdt gr gram kg ml buah siung biji iris tipis halus sedikit untuk dan atau yang '
    'dengan suka jika sesuai selera potong ukuran sedang besar kecil sebutir lembar ruas butir bungkus bks '
    'sachet ekor batang dipotong diiris dihaluskan dicincang dimemarkan dikupas dicuci disuwir direbus digeprek'.split()
)

def bersihkan_frasa(frasa):
    frasa = re.sub(r'[^a-z\s]', ' ', str(frasa).lower())
    tokens = [NORMALISASI.get(t, t) for t in frasa.split() if t not in STOPWORDS_DAPUR and len(t) > 1]
    return " ".join(tokens)

class SmartCookAnalyzer:
    def __init__(self, maks_ngram=2):
        self.maks_ngram = maks_ngram
    def __call__(self, doc):
        terms = []
        for frasa in str(doc).split(','):
            b = bersihkan_frasa(frasa)
            tokens = b.split()
            terms += tokens
            if self.maks_ngram >= 2:
                terms += [a + ' ' + b for a, b in zip(tokens, tokens[1:])]
        return terms

def main():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    project_dir = os.path.dirname(base_dir)
    models_dir = os.path.join(project_dir, 'backend_ml', 'models')
    os.makedirs(models_dir, exist_ok=True)
    
    # Gunakan dataset recount yang sudah tervalidasi
    csv_path = os.path.join(base_dir, 'resep_nutrisi_recount.csv')
    print(f"[1/4] Memuat dataset recount dari {csv_path}...")
    df_raw = pd.read_csv(csv_path, encoding='utf-8-sig')
    
    KATEGORI_VALID = {'ayam', 'sapi', 'ikan', 'udang', 'telur', 'tahu', 'tempe', 'kambing'}
    mask_valid = df_raw['Category'].isin(KATEGORI_VALID) & ~df_raw['Title'].astype(str).str.match(r'^\d+\)') & df_raw['URL'].notna()
    df = df_raw[mask_valid].copy()
    
    for c in ['Total Steps', 'kalori_kkal', 'protein_g', 'lemak_g', 'karbohidrat_g', 'berat_g', 'cakupan_bahan']:
        if c in df.columns:
            df[c] = pd.to_numeric(df[c], errors='coerce')
            
    df = df.dropna(subset=['Title', 'Steps', 'Ingredients Normalized', 'Total Steps', 'kalori_kkal', 'berat_g', 'cakupan_bahan'])
    df = df.drop_duplicates('URL')
    
    # Filter gizi andal
    reliable = (df['kalori_kkal'] > 0) & (df['berat_g'] >= 100) & (df['cakupan_bahan'] >= 0.8) & (df['cakupan_bahan'] <= 1.0)
    df = df[reliable].copy().reset_index(drop=True)
    df['id'] = df.index
    
    doc_col = 'Ingredients Normalized'
    df['doc'] = df['Title'].astype(str) + " , " + df[doc_col].fillna('').astype(str)
    
    print(f"Dataset recount bersih: {len(df):,} resep siap dimodelkan.")
    
    # ── MODUL 2: Klasifikasi Kategori Resep (Auto-tagging) ───────────────────
    print("[2/4] Melatih Modul 2 (Klasifikasi Kategori Resep)...")
    analyzer = SmartCookAnalyzer(2)
    vec_kategori = TfidfVectorizer(analyzer=analyzer, min_df=2, sublinear_tf=True)
    X_kat = vec_kategori.fit_transform(df['doc'])
    y_kat = df['Category']
    
    model_lr = LogisticRegression(max_iter=1000, C=5.0, random_state=SEED)
    model_lr.fit(X_kat, y_kat)
    
    joblib.dump(vec_kategori, os.path.join(models_dir, 'vec_kategori.joblib'))
    joblib.dump(model_lr, os.path.join(models_dir, 'model_kategori_lr.joblib'))
    print("Modul 2 tersimpan: vec_kategori.joblib, model_kategori_lr.joblib")
    
    # ── MODUL 3: Diet Personal BMI x TDEE (Decision Tree) ────────────────────
    print("[3/4] Melatih Modul 3 (Decision Tree Diet Personal BMI x TDEE)...")
    aktivitas_map = {'sedentary': 1.2, 'ringan': 1.375, 'sedang': 1.55, 'aktif': 1.725, 'sangat_aktif': 1.9}
    n_sintetis = 3000
    syn_jk = np.random.choice(['L', 'P'], size=n_sintetis)
    syn_u = np.random.randint(15, 65, size=n_sintetis)
    syn_t = np.random.normal(165, 10, size=n_sintetis).clip(140, 200).round(1)
    syn_b = np.random.normal(68, 18, size=n_sintetis).clip(35, 150).round(1)
    syn_akt = np.random.choice(list(aktivitas_map.keys()), size=n_sintetis)

    syn_bmi = np.round(syn_b / ((syn_t / 100.0) ** 2), 2)
    syn_bmr = 10 * syn_b + 6.25 * syn_t - 5 * syn_u + np.where(syn_jk == 'L', 5, -161)
    syn_tdee = np.round(syn_bmr * np.vectorize(aktivitas_map.get)(syn_akt)).astype(int)
    syn_skor = np.round(syn_bmi * syn_tdee, 2)
    y_diet = np.select(
        [syn_bmi >= 30.0, syn_bmi >= 25.0, syn_bmi >= 18.5],
        ['Diet Ketat (Defisit Besar)', 'Diet Ringan (Defisit Ringan)', 'Maintenance (Seimbang)'],
        default='Bulking (Surplus)',
    )
    X_diet = pd.DataFrame({'BMI': syn_bmi, 'TDEE': syn_tdee, 'Skor_BMI_TDEE': syn_skor})

    dt_diet = DecisionTreeClassifier(max_depth=5, random_state=SEED).fit(X_diet, y_diet)
    scaler_diet = StandardScaler()
    X_diet_scaled = scaler_diet.fit_transform(X_diet)
    lr_diet = LogisticRegression(max_iter=1000, random_state=SEED).fit(X_diet_scaled, y_diet)

    for fname, obj in [('model_diet_dt.joblib', dt_diet), ('model_diet_lr.joblib', lr_diet), ('scaler_diet.joblib', scaler_diet)]:
        joblib.dump(obj, os.path.join(models_dir, fname))
    print(f"Modul 3 tersimpan (DT acc: {dt_diet.score(X_diet, y_diet):.2%}, LR acc: {lr_diet.score(X_diet_scaled, y_diet):.2%}): model_diet_dt.joblib, model_diet_lr.joblib, scaler_diet.joblib")
    
    # ── MODUL 1: Rekomendasi TF-IDF Cosine Similarity ────────────────────────
    print("[4/4] Menyimpan artefak Modul 1 (TF-IDF Content Recommender)...")
    vec_recom = TfidfVectorizer(analyzer=analyzer, min_df=1, sublinear_tf=True, norm='l2')
    matrix_recom = vec_recom.fit_transform(df['doc'])
    
    cols = ['id', 'Title', 'Category', 'kalori_kkal', 'protein_g', 'lemak_g', 'karbohidrat_g', 'berat_g', 'Steps', 'URL']
    available_cols = [c for c in cols if c in df.columns]
    recipes_meta = df[available_cols].to_dict(orient='records')
    
    joblib.dump(vec_recom, os.path.join(models_dir, 'vec_recom.joblib'))
    joblib.dump(matrix_recom, os.path.join(models_dir, 'matrix_recom.joblib'))
    joblib.dump(recipes_meta, os.path.join(models_dir, 'recipes_meta.joblib'))
    print("Modul 1 tersimpan: vec_recom.joblib, matrix_recom.joblib, recipes_meta.joblib")
    
    shutil.copy(KAMUS_PATH, os.path.join(models_dir, 'kamus_normalisasi.json'))
    print("Kamus tersalin: kamus_normalisasi.json")
    
    print("\n[SUKSES LENGKAP] Semua 3 Modul Model ML telah berhasil dilatih dan diekspor ke backend_ml/models/!")

if __name__ == '__main__':
    main()
