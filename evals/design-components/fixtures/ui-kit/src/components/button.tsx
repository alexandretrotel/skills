type Props = {
  children: React.ReactNode;
  variant?: "primary" | "ghost";
  onClick?: () => void;
  className?: string;
};

export function Button({ children, variant = "primary", onClick, className }: Props) {
  const base = "inline-flex h-9 items-center rounded-md px-4 text-sm font-medium";
  const variants = {
    primary: "bg-blue-600 text-white hover:bg-blue-700",
    ghost: "bg-transparent hover:bg-gray-100",
  };
  return (
    <button className={base + " " + variants[variant] + " " + className} onClick={onClick}>
      {children}
    </button>
  );
}
