export const FACULTY_DATA = [
  {
    name: 'Dr. Ananya Deshmukh',
    initials: 'AD',
    role: 'Professor & Head of Department',
    specialization: 'Cloud & DevOps',
    office: 'Room B-301 | Tue & Thu 2–4 PM',
    bio: 'Leads cloud-native architecture, Infrastructure as Code, and distributed systems.',
  },
  {
    name: 'Prof. Rohan Mehta',
    initials: 'RM',
    role: 'Associate Professor',
    specialization: 'Cybersecurity',
    office: 'Room B-305 | Mon & Wed 11 AM–1 PM',
    bio: 'Focuses on zero-trust cloud security, IAM governance, and network defense.',
  },
  {
    name: 'Dr. Priya Nair',
    initials: 'PN',
    role: 'Associate Professor',
    specialization: 'AI & Data Science',
    office: 'Room B-308 | Wed & Fri 3–5 PM',
    bio: 'Researches scalable machine learning pipelines and edge inference.',
  },
  {
    name: 'Prof. Vikram Joshi',
    initials: 'VJ',
    role: 'Assistant Professor',
    specialization: 'Cloud & DevOps',
    office: 'Room B-312 | Tue & Fri 10 AM–12 PM',
    bio: 'Coordinates IT317E DevOps Engineering, CI/CD automation, and site reliability.',
  },
  {
    name: 'Dr. Sneha Iyer',
    initials: 'SI',
    role: 'Assistant Professor',
    specialization: 'AI & Data Science',
    office: 'Room B-314 | Mon & Thu 1–3 PM',
    bio: 'Specializes in natural language processing and data engineering systems.',
  },
  {
    name: 'Prof. Arjun Rao',
    initials: 'AR',
    role: 'Assistant Professor',
    specialization: 'Cybersecurity',
    office: 'Room B-316 | Tue & Thu 11 AM–1 PM',
    bio: 'Guides applied cryptography, DevSecOps scanning, and ethical hacking labs.',
  },
];

export const COURSES_DATA = [
  {
    code: 'IT317E',
    title: 'DevOps Engineering & Cloud CI/CD',
    track: 'Cloud & DevOps',
    credits: 4,
    semester: 'Semester VI',
    summary:
      'Infrastructure as Code with Terraform, automated CI/CD pipelines, artifact promotion, and observability.',
  },
  {
    code: 'IT301',
    title: 'Cloud Architecture & Distributed Systems',
    track: 'Cloud & DevOps',
    credits: 4,
    semester: 'Semester V',
    summary:
      'Edge delivery with CDNs, object storage security, fault tolerance, and serverless design patterns.',
  },
  {
    code: 'IT204',
    title: 'Data Structures, Algorithms & Complexity',
    track: 'Core',
    credits: 4,
    semester: 'Semester III',
    summary:
      'Foundational algorithmic problem solving, trees, graphs, and performance analysis.',
  },
  {
    code: 'IT208',
    title: 'Operating Systems & Computer Networks',
    track: 'Core',
    credits: 4,
    semester: 'Semester IV',
    summary:
      'Process scheduling, memory management, TCP/IP, DNS, TLS, and HTTP/2 protocols.',
  },
  {
    code: 'IT312',
    title: 'Applied Machine Learning & MLOps',
    track: 'AI & Security',
    credits: 3,
    semester: 'Semester VI',
    summary:
      'Supervised and unsupervised models, evaluation metrics, and reproducible model deployment.',
  },
  {
    code: 'IT320',
    title: 'Application Security & Cryptography',
    track: 'AI & Security',
    credits: 3,
    semester: 'Semester VII',
    summary:
      'Least-privilege IAM, TLS/ACM certificates, dependency auditing, and secure SDLC.',
  },
];

export const LABS_DATA = [
  {
    name: 'Cloud & DevOps Automation Lab',
    room: 'Lab B-302',
    capacity: '40 Workstations',
    focus: 'Terraform, AWS CLI, CI/CD pipelines, Git workflows, and monitoring dashboards.',
  },
  {
    name: 'Cybersecurity & Network Defense Lab',
    room: 'Lab B-304',
    capacity: '32 Workstations',
    focus: 'TLS/PKI inspection, IAM policy auditing, packet analysis, and vulnerability testing.',
  },
  {
    name: 'AI & High-Performance Computing Lab',
    room: 'Lab B-306',
    capacity: '36 GPU Nodes',
    focus: 'Deep learning training, computer vision, and distributed data processing.',
  },
  {
    name: 'Full-Stack Web & Edge Systems Lab',
    room: 'Lab B-309',
    capacity: '40 Workstations',
    focus: 'Modern frontend engineering, Vite bundling, accessibility, and CDN optimization.',
  },
];

export const RESEARCH_DATA = [
  {
    area: 'Zero-Trust Cloud Delivery',
    lead: 'Dr. Ananya Deshmukh & Prof. Rohan Mehta',
    summary:
      'Evaluating Origin Access Control (OAC) and automated cache invalidation latency across global edge POPs.',
  },
  {
    area: 'Green & Serverless Computing',
    lead: 'Prof. Vikram Joshi',
    summary:
      'Measuring cost and carbon efficiency of static edge hosting compared to always-on compute tiers.',
  },
  {
    area: 'Automated DevSecOps Pipelines',
    lead: 'Dr. Priya Nair & Prof. Arjun Rao',
    summary:
      'Integrating static dependency auditing and immutable artifact promotion into academic CI/CD workflows.',
  },
];

export const EVENTS_DATA = [
  {
    day: '18',
    month: 'Jan',
    category: 'Workshop',
    title: 'Hands-On Terraform & AWS CloudFront OAC Workshop',
    details: '10:00 AM – 1:00 PM | Cloud & DevOps Lab (B-302) | Open to Third-Year IT Students',
  },
  {
    day: '25',
    month: 'Jan',
    category: 'Hackathon',
    title: 'IT Dept. 24-Hour Cloud & DevSecOps Sprint',
    details: '9:00 AM Onwards | Main Auditorium | Teams of 2–4',
  },
  {
    day: '04',
    month: 'Feb',
    category: 'Seminar',
    title: 'Guest Lecture: Observability, Rollbacks & Incident Response',
    details: '3:00 PM – 4:30 PM | Seminar Hall A | Industry SRE Speaker',
  },
];
